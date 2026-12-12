select
    $1::variant as content,
    metadata$filename::varchar as dwh_file_name,
    metadata$start_scan_time::timestamp_ltz as dwh_loaded_at
from {{ var('landing_stage') }} (
    file_format => '{{ target.database }}.land_raw.json_file',
    pattern => 'EV_Roam_charging_stations.json'
)
