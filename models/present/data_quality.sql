{#  one row per data quality check: rows affected and how they were handled
    feeds the "Data notes" page
#}
with vehicles as (
    select * from {{ ref('stage_vehicles') }}
),

sites as (
    select * from {{ ref('stage_charging_sites') }}
),

connectors as (
    select * from {{ ref('stage_charging_connectors') }}
),

checks as (
    select 1 as check_order, 'Vehicles' as source_name, 'Rows on register' as check_name,
        count(*) as rows_affected, 'Info' as handling
    from vehicles
    union all
    select 3, 'Vehicles', 'Ordinary hybrids (never plug in)',
        count_if(ev_category = 'Hybrid (no plug)'), 'Excluded'
    from vehicles
    union all
    select 4, 'Vehicles', 'BEV / PHEV but not a light vehicle',
        count_if(ev_category in ('BEV', 'PHEV') and not is_light_vehicle), 'Excluded'
    from vehicles
    union all
    select 5, 'Vehicles', 'Invalid or missing registration month',
        count_if(first_reg_month_start is null), 'Excluded'
    from vehicles
    union all
    select 15, 'Vehicles', 'District misspelt in register (AUKLAND)',
        count_if(dq_tla_misspelt), 'Corrected to AUCKLAND'
    from vehicles
    union all
    select 6, 'Vehicles', 'In-scope EVs with no district match',
        count_if(district_name = 'Unknown'), 'Kept as Unknown district'
    from {{ ref('core_fact_ev_registrations') }}
    union all
    select 7, 'Sites', 'Sites in file', count(*), 'Info'
    from sites
    union all
    select 8, 'Sites', 'No first operational date',
        count_if(dq_missing_operational_date), 'In today''s totals, not in timeline'
    from sites
    union all
    select 9, 'Sites', 'Operational date after snapshot',
        count_if(dq_date_after_snapshot), 'In today''s totals, not in timeline'
    from sites
    union all
    select 10, 'Sites', 'Coordinates missing or outside NZ',
        count_if(dq_outside_nz), 'Excluded'
    from sites
    union all
    select 11, 'Sites', 'No district match (postcode or town name)',
        count_if(district_name = 'Unknown'), 'Kept as Unknown district'
    from {{ ref('core_dim_charging_site') }}
    union all
    select 12, 'Connectors', 'Connector groups', count(*), 'Info'
    from connectors
    union all
    select 13, 'Connectors', 'Not operative (inoperative / unknown)',
        count_if(connector_status <> 'Operative'), 'Excluded from supply'
    from connectors
    union all
    select 14, 'Connectors', 'Labelled DC but socketed (likely AC)',
        count_if(dq_suspect_current_label), 'Flagged, speed taken from kW'
    from connectors
)

select
    check_order,
    source_name,
    check_name,
    rows_affected,
    handling
from checks
