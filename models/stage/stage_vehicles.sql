{#  grain: one row per vehicle on the register
    cleans and classifies only; scope rules (BEV/PHEV light vehicles, 2015+) are applied in core
#}

with source as (
    select *
    from {{ ref('motor_vehicle_register') }}
),

typed as (
    select
        objectid as vehicle_id,                     -- unique in the file (checked by test)
        upper({{ clean_text('motive_power') }}) as motive_power,
        upper({{ clean_text('vehicle_type') }}) as vehicle_type,
        first_nz_registration_year::number as first_reg_year,
        first_nz_registration_month::number as first_reg_month,
        upper({{ clean_text('tla') }}) as tla_raw,
        postcode::number as postcode
    from source
)

select
    vehicle_id,
    {# Typo #}
    case when tla_raw = 'AUKLAND' then 'AUCKLAND' else tla_raw end as tla_name,
    tla_raw = 'AUKLAND' as dq_tla_misspelt,
    {# the population file is mixed case with macrons #}
    translate(tla_name, 'ĀĒĪŌŪ', 'AEIOU') as district_match_key,
    postcode,
    case
        when first_reg_month between 1 and 12
            then date_from_parts(first_reg_year, first_reg_month, 1)
    end as first_reg_month_start,
    case motive_power
        when 'ELECTRIC' then 'BEV'
        when 'PLUGIN PETROL HYBRID' then 'PHEV'
        when 'PETROL HYBRID' then 'Hybrid (no plug)'
        else 'Other'
    end as ev_category,
    vehicle_type in ('PASSENGER CAR/VAN', 'GOODS VAN/TRUCK/UTILITY') as is_light_vehicle

from typed
