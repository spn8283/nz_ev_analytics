{#  grain: one row per charging site
    source is a JSON array with one object per site (flat keys, no GeoJSON "properties").
    Works whether the file was loaded as one array row or one row per site (strip_outer_array).
#}
with source as (
    select
        f.value:OBJECTID::number(38, 0) as site_id,
        {{ clean_text('f.value:NAME::varchar') }} as site_name,
        {{ clean_text('f.value:OPERATOR::varchar') }} as operator_raw,
        {{ clean_text('f.value:ADDRESS::varchar') }} as address,
        try_to_double(f.value:latitude::varchar) as latitude,
        try_to_double(f.value:longitude::varchar) as longitude,
        try_to_date(f.value:dateFirstOperational::varchar, 'DD/MM/YYYY') as first_operational_date,
        try_to_number(f.value:numberOfConnectors::varchar) as connector_count_stated,
        f.value:connectorsList::varchar as connectors_list
    from {{ ref('ev_roam_charging_stations') }} as j,
        lateral flatten(
            input => iff(is_array(j.content), j.content, array_construct(j.content))
        ) as f
)

select
    site_id,
    site_name,
    address,
    latitude,
    longitude,
    first_operational_date,
    connector_count_stated,
    connectors_list,

    {# the only operator spelt two ways in the file: "ChargeNet NZ" / "Chargenet NZ" #}
    case
        when upper(operator_raw) = 'CHARGENET NZ' then 'ChargeNet NZ'
        else operator_raw
    end as operator_name,

    {#  postcode = the LAST 4-digit number in the address ("4155 Great North Road, Auckland 0602" -> 0602);
        taking the first one would pick up street numbers like 4155 (24 sites in the real file)
    #}
    regexp_substr(address, '.*\\b(\\d{4})\\b', 1, 1, 'e', 1) as postcode,

    {# data quality flags #}
    first_operational_date is null as dq_missing_operational_date,
    first_operational_date > '{{ var("snapshot_date") }}'::date
        as dq_date_after_snapshot,
    latitude is null
    or longitude is null
    or not (latitude between -47.5 and -34 and longitude between 166 and 179)
        as dq_outside_nz

from source
