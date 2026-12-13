select
    connectors.connector_key,
    connectors.site_id,
    connectors.power_kw,
    connectors.speed_band,
    connectors.power_kw >= 50 as is_rapid,
    connectors.connector_status = 'Operative' as is_operative,
    connectors.connector_count
from {{ ref('stage_charging_connectors') }} as connectors
inner join {{ ref('core_dim_charging_site') }} as sites
    on connectors.site_id = sites.site_id
