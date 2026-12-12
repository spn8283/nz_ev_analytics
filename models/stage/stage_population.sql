{#  grain: one row per district, using the estimate closest to the snapshot date
    this file is also the master list of districts (67 territorial authorities)
#}
with source as (
    select population.* from {{ ref('population') }} as population
)

select
    {{ clean_text('ta_name') }} as district_name,
    {# same key as stage_vehicles: upper case, macrons removed #}
    translate(upper(district_name), 'ĀĒĪŌŪ', 'AEIOU') as district_match_key,
    year as population_year,
    population
from source
qualify row_number() over (
    partition by district_name
    order by
        abs(
            datediff(
                'day',
                date_from_parts(population_year, 6, 30),
                '{{ var("snapshot_date") }}'::date
            )
        )
) = 1
