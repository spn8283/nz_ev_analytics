{#  grain: one row per in-scope vehicle
    scope: plug-in (BEV + PHEV) light vehicles, first NZ registration Jan 2015 to snapshot date
    ordinary hybrids never plug in, so they are not demand for public charging
#}
with vehicles as (
    select * from {{ ref('stage_vehicles') }}
),

districts as (
    select
        district_name,
        district_match_key
    from {{ ref('core_dim_district') }}
)

select
    vehicles.vehicle_id,
    vehicles.ev_category,
    year(vehicles.first_reg_month_start) as first_reg_year,
    coalesce(districts.district_name, 'Unknown') as district_name
from vehicles
left join districts
    on vehicles.district_match_key = districts.district_match_key

where
    vehicles.ev_category in ('BEV', 'PHEV') {# Pure EVs #} 
    and vehicles.is_light_vehicle {# Only Cars no Buses or Other #} 
    and vehicles.first_reg_month_start {# avoid nulls entries #} 
    between date_from_parts(
        {{ var('first_reg_year') }}, 1, 1
    ) and '{{ var("snapshot_date") }}'::date {# Filter by registration date #} 
