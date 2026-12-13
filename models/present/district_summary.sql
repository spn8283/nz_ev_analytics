{#  grain: one row per district (plus Unknown)
    today's position: EVs on the register vs operative public connectors, scaled by population
#}
with evs as (
    select
        district_name,
        count(*) as evs,
        count_if(ev_category = 'BEV') as bevs,
        count_if(ev_category = 'PHEV') as phevs
    from {{ ref('core_fact_ev_registrations') }}
    group by 1
),

supply as (
    select
        sites.district_name,
        count(distinct sites.site_id) as charging_sites,
        sum(connectors.connector_count) as operative_connectors,
        sum(iff(connectors.is_rapid, connectors.connector_count, 0)) as rapid_connectors
    from {{ ref('core_fact_charging_connector') }} as connectors
    inner join {{ ref('core_dim_charging_site') }} as sites
        on connectors.site_id = sites.site_id
    where connectors.is_operative
    group by 1
),

joined as (
    select
        districts.district_name,
        districts.population,
        coalesce(evs.evs, 0) as evs,
        coalesce(evs.bevs, 0) as bevs,
        coalesce(evs.phevs, 0) as phevs,
        coalesce(supply.charging_sites, 0) as charging_sites,
        coalesce(supply.operative_connectors, 0) as operative_connectors,
        coalesce(supply.rapid_connectors, 0) as rapid_connectors
    from {{ ref('core_dim_district') }} as districts
    left join evs on districts.district_name = evs.district_name
    left join supply on districts.district_name = supply.district_name
)

select
    district_name,
    district_name = 'Unknown' as is_unknown,
    population,
    evs,
    bevs,
    phevs,
    charging_sites,
    operative_connectors,
    rapid_connectors,
    round(bevs / nullif(operative_connectors, 0), 1) as bevs_per_connector,
    round(evs / nullif(operative_connectors, 0), 1) as evs_per_connector,
    round(evs / nullif(population, 0) * 1000, 1) as evs_per_1k_people,
    round(operative_connectors / nullif(population, 0) * 10000, 1) as connectors_per_10k_people
from joined
