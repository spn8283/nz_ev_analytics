{#  grain: one row per calendar year, 2015 to the snapshot year
    national trend: new EVs and new public connectors each year, running totals and the ratio
    connectors opened before 2015 are counted in 2015 so the running total starts at the right level;
    connectors with no (or a future) opening date are not in this view, only in today's totals
#}
with years as (
    select {{ var('first_reg_year') }} + row_number() over (order by seq4()) - 1 as calendar_year
    from table(generator(rowcount => 50))
    qualify calendar_year <= year('{{ var("snapshot_date") }}'::date)
),

vehicles_by_year as (
    select
        first_reg_year as calendar_year,
        count_if(ev_category = 'BEV') as new_bevs,
        count_if(ev_category = 'PHEV') as new_phevs
    from {{ ref('core_fact_ev_registrations') }}
    group by 1
),

connectors_by_year as (
    select
        greatest(sites.first_operational_year, {{ var('first_reg_year') }}) as calendar_year,
        sum(connectors.connector_count) as new_connectors
    from {{ ref('core_fact_charging_connector') }} as connectors
    inner join {{ ref('core_dim_charging_site') }} as sites
        on connectors.site_id = sites.site_id
    where connectors.is_operative and sites.first_operational_year is not null
    group by 1
),

yearly as (
    select
        years.calendar_year,
        years.calendar_year = year('{{ var("snapshot_date") }}'::date) as is_part_year,
        coalesce(vehicles_by_year.new_bevs, 0) as new_bevs,
        coalesce(vehicles_by_year.new_phevs, 0) as new_phevs,
        coalesce(connectors_by_year.new_connectors, 0) as new_connectors
    from years
    left join vehicles_by_year on years.calendar_year = vehicles_by_year.calendar_year
    left join connectors_by_year on years.calendar_year = connectors_by_year.calendar_year
),

running as (
    select
        *,
        new_bevs + new_phevs as new_evs,
        sum(new_bevs) over (order by calendar_year) as bevs_to_date,
        sum(new_bevs + new_phevs) over (order by calendar_year) as evs_to_date,
        sum(new_connectors) over (order by calendar_year) as connectors_to_date
    from yearly
)

select
    calendar_year,
    is_part_year,
    new_bevs,
    new_phevs,
    new_evs,
    new_connectors,
    bevs_to_date,
    evs_to_date,
    connectors_to_date,
    round(bevs_to_date / nullif(connectors_to_date, 0), 1) as bevs_per_connector,
    round(evs_to_date / nullif(connectors_to_date, 0), 1) as evs_per_connector
from running
