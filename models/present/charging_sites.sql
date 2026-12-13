{# grain: one row per charging site, for the map #}

with supply as (
    select
        site_id,
        sum(iff(is_operative, connector_count, 0)) as operative_connectors,
        sum(iff(is_operative and is_rapid, connector_count, 0)) as rapid_connectors,
        max(power_kw) as max_power_kw
    from {{ ref('core_fact_charging_connector') }}
    group by 1
)

select
    sites.site_id,
    sites.site_name,
    sites.operator_name,
    sites.district_name,
    sites.latitude,
    sites.longitude,
    sites.first_operational_year,
    coalesce(supply.operative_connectors, 0) as operative_connectors,
    coalesce(supply.rapid_connectors, 0) as rapid_connectors,
    supply.max_power_kw,
    case
        when supply.max_power_kw is null then 'Unknown'
        when supply.max_power_kw < 22 then 'Slow (<22 kW)'
        when supply.max_power_kw < 50 then 'Fast (22-49 kW)'
        when supply.max_power_kw < 150 then 'Rapid (50-149 kW)'
        else 'Ultra-rapid (150 kW+)'
    end as fastest_speed_band
from {{ ref('core_dim_charging_site') }} as sites
left join supply
    on sites.site_id = supply.site_id
