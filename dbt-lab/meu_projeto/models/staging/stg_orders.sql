select
    order_id,
    customer_id,
    total_amount,
    region,
    updated_at
from {{ source('data_eng_lab', 'orders') }}
where total_amount is not null
