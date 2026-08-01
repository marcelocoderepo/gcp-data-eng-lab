-- falha se alguma região tiver receita negativa
select *
from {{ ref('revenue_by_region') }}
where total_revenue < 0
