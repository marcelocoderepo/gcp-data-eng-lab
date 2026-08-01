select
    region,
    count(distinct order_id) as total_orders,
    sum(total_amount) as total_revenue
from {{ ref('stg_orders') }}
group by region
