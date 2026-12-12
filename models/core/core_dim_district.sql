{#  grain: one row per district (67 Stats NZ territorial authorities) plus an Unknown member
    the population file is the master list; district_match_key is the join key to the other sources
#}
select
    district_name,
    district_match_key,
    population,
    population_year
from {{ ref('stage_population') }}

union all

select
    'Unknown' as district_name,
    null as district_match_key,
    null as population,
    null as population_year
