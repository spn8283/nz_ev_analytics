{#  grain: one row per connector group within a site
    connectors_list in file as: {AC, 32 kW, Type 2 Socketed, Status: Operative, Count:9} 
    spliting connector using split_to_table for each row in connectors_list, then parsing the fields into columns.
#}

with sites as (
    select
        stage_charging_sites.site_id,
        stage_charging_sites.connectors_list
    from {{ ref('stage_charging_sites') }} as stage_charging_sites
),
 
split as (
    select
        t.site_id,
        f.index as connector_seq,
        trim(f.value, '{} ') as charger_item
    from sites as t,
        lateral split_to_table(t.connectors_list, '},{') as f
),

{#  "AC, 32 kW, Type 2 Socketed, Status: Operative, Count:9"
    1    2          3                 4              5
#}
parsed as (
    select
        site_id,
        connector_seq,
        upper(trim(split_part(charger_item, ',', 1))) as current_type,
        try_to_double(trim(replace(split_part(charger_item, ',', 2), 'kW', ''))) as power_kw,
        trim(split_part(charger_item, ',', 3)) as plug_type,
        {{ clean_text("replace(split_part(charger_item, ',', 4), 'Status:', '')") }} as connector_status,
        coalesce(try_to_number(trim(replace(split_part(charger_item, ',', 5), 'Count:', ''))), 1)
            as connector_count
    from split
)

select
    {{ dbt_utils.generate_surrogate_key(['site_id', 'connector_seq']) }} as connector_key,
    site_id,
    power_kw,
    connector_status,
    connector_count,
    {# https://www.nzta.govt.nz/partners/planning-and-investment/planning/transport-planning/planning-for-electric-vehicles/national-guidance-for-public-electric-vehicle-charging-infrastructure/charging-point-connectors-and-socket-outlets #}
    case
        when power_kw is null then 'Unknown'
        when power_kw < 22 then 'Slow (<22 kW)'
        when power_kw < 50 then 'Fast (22-49 kW)'
        when power_kw < 150 then 'Rapid (50-149 kW)'
        else 'Ultra-rapid (150 kW+)'
    end as speed_band,

    {# type 2 socketed outlets are AC in practice #}
    plug_type ilike '%socketed%' and current_type = 'DC' as dq_suspect_current_label

from parsed
