{#  grain: one row per postcode
    each postcode maps to the district most of its registered vehicles belong to;
    used to place charging sites in a district (no boundary polygons available)
#}

with postcode_counts as (
    select
        lpad(vehicles.postcode::varchar, 4, '0') as postcode,
        districts.district_name,
        count(*) as vehicle_count
    from {{ ref('stage_vehicles') }} as vehicles
    inner join {{ ref('core_dim_district') }} as districts
        on vehicles.district_match_key = districts.district_match_key
    where vehicles.postcode between 1 and 9999
    group by 1, 2
)

select
    postcode,
    district_name,
    vehicle_count
from postcode_counts
qualify
    row_number()
        over (partition by postcode order by vehicle_count desc, district_name asc)
    = 1
