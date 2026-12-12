{# grain: one row per charging site in NZ
    district: postcode in the address first, then a district place name in the address
#}
with sites as (
    select stage_charging_sites.* from {{ ref('stage_charging_sites') }} as stage_charging_sites
    where not stage_charging_sites.dq_outside_nz
),

district_candidates as (
    select
        sites.site_id,
        postcode_map.district_name,
        'Postcode' as district_method,
        1 as priority
    from sites
    inner join {{ ref('core_postcode_district_map') }} as postcode_map
        on sites.postcode = postcode_map.postcode

    union all

    {# "CHRISTCHURCH CITY" -> "CHRISTCHURCH", "FAR NORTH DISTRICT" -> "FAR NORTH" #}
    select
        sites.site_id,
        districts.district_name,
        'Town name' as district_method,
        2 as priority
    from sites
    inner join {{ ref('core_dim_district') }} as districts
        on
            districts.district_match_key is not null
            and regexp_like(
                upper(sites.address),
                '(.*[^A-Z])?'
                || regexp_replace(
                    districts.district_match_key, ' (DISTRICT|CITY|TERRITORY)$', ''
                )
                || '([^A-Z].*)?',
                's'
            )
),

site_district as (
    select
        site_id,
        district_name,
        district_method
    from district_candidates
    qualify
        row_number()
            over (partition by site_id order by priority, district_name)
        = 1
)

select
    sites.site_id,
    sites.site_name,
    sites.operator_name,
    sites.address,
    sites.latitude,
    sites.longitude,
    coalesce(site_district.district_name, 'Unknown') as district_name,
    coalesce(site_district.district_method, 'Unmatched') as district_method,
    {# timeline year; null when the date is missing or after the snapshot
       (those sites still count in today's totals)
    #}
    case
        when
            not sites.dq_missing_operational_date
            and not sites.dq_date_after_snapshot
            then year(sites.first_operational_date)
    end as first_operational_year

from sites
left join site_district
    on sites.site_id = site_district.site_id
