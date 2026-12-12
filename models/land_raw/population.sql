select
    $1::text as ta_name,
    $2::number(4, 0) as year,
    $3::number(7, 0) as population,
    $4::boolean as is_provisional,
    metadata$filename::varchar as dwh_file_name,
    metadata$start_scan_time::timestamp_ltz as dwh_loaded_at
from {{ var('landing_stage') }} (
    file_format => '{{ target.database }}.land_raw.csv_file_without_header',
    pattern => 'population.csv'
)
