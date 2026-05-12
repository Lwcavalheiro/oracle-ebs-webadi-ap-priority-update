-- =============================================================================
-- FILE: XXAP_ABERTO_WEBADI_VW.sql
-- PURPOSE: Custom view exposing open AP invoice installments for WebADI
--          mass payment priority update integrator (XXAP_PRI).
-- MODULE:  Oracle EBS R12 – Accounts Payable
-- OBJECT:  XXAP_ABERTO_WEBADI_VW
-- =============================================================================

CREATE OR REPLACE VIEW XXAP_ABERTO_WEBADI_VW AS
SELECT
    hou.name                          AS organizacao
   ,apsa.due_date                     AS data_vencimento
   ,aia.pay_group_lookup_code         AS grupo_pagamento
   ,asu.vendor_name                   AS fornecedor
   ,aia.invoice_num                   AS num_nf
   ,aia.invoice_amount                AS valor_nf
   ,aia.invoice_date                  AS data_nf
   ,apsa.payment_num                  AS parcela
   ,apsa.payment_priority             AS prioridade
   ,aia.invoice_currency_code         AS moeda_titulo
   ,aia.exchange_rate                 AS taxa_titulo
   ,NVL(apsa.amount_remaining, 0)     AS valor_parcela
   ,aia.invoice_id
   ,aia.org_id
FROM
    apps.ap_invoices_all          aia
   ,apps.ap_suppliers             asu
   ,apps.ap_payment_schedules_all apsa
   ,apps.hr_operating_units       hou
WHERE
    aia.invoice_id             = apsa.invoice_id
AND aia.vendor_id              = asu.vendor_id
AND aia.org_id                 = hou.organization_id
-- Exclude cancelled invoices
AND aia.cancelled_date         IS NULL
-- Exclude fully paid installments
AND apsa.payment_status_flag  <> 'Y'
-- Exclude org_id 82 (internal/excluded operating unit)
AND hou.organization_id        NOT IN (82)
-- Data cutoff: only invoices created from 2016 onwards
AND TRUNC(aia.creation_date)  >= TO_DATE('01/01/2016', 'DD/MM/YYYY')
-- Dynamically exclude priority codes configured in lookup
AND apsa.payment_priority NOT IN (
    SELECT flv.lookup_code
      FROM apps.fnd_lookup_values flv
     WHERE flv.lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
       AND flv.description  = 'PRIORIDADE'
       AND flv.enabled_flag = 'Y'
       AND flv.tag          = 'EXCLUIR'
       AND flv.language     = 'PTB'
)
-- Dynamically exclude payment groups configured in lookup
AND aia.pay_group_lookup_code NOT IN (
    SELECT flv.lookup_code
      FROM apps.fnd_lookup_values flv
     WHERE flv.lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
       AND flv.description  = 'GRUPO_PAGAMENTO'
       AND flv.enabled_flag = 'Y'
       AND flv.tag          = 'EXCLUIR'
       AND flv.language     = 'PTB'
)
;


-- =============================================================================
-- DIAGNOSTIC QUERIES
-- =============================================================================

-- 1. Count open installments by organization and payment group
SELECT
    organizacao
   ,grupo_pagamento
   ,COUNT(*)          AS total_parcelas
   ,SUM(valor_parcela) AS total_valor
FROM XXAP_ABERTO_WEBADI_VW
GROUP BY organizacao, grupo_pagamento
ORDER BY organizacao, grupo_pagamento
;

-- 2. Check which priorities are excluded via lookup
SELECT lookup_code, meaning, description, tag, enabled_flag
  FROM apps.fnd_lookup_values
 WHERE lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
   AND description  = 'PRIORIDADE'
   AND language     = 'PTB'
ORDER BY lookup_code
;

-- 3. Check which payment groups are excluded via lookup
SELECT lookup_code, meaning, description, tag, enabled_flag
  FROM apps.fnd_lookup_values
 WHERE lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
   AND description  = 'GRUPO_PAGAMENTO'
   AND language     = 'PTB'
ORDER BY lookup_code
;

-- =============================================================================
-- COLUMN REFERENCE
-- =============================================================================
-- organizacao      : Operating unit name (HR_OPERATING_UNITS)
-- data_vencimento  : Installment due date
-- grupo_pagamento  : Payment group (PAY_GROUP_LOOKUP_CODE)
-- fornecedor       : Vendor name
-- num_nf           : Invoice number
-- valor_nf         : Total invoice amount
-- data_nf          : Invoice date
-- parcela          : Installment number
-- prioridade       : Payment priority (editable via WebADI)
-- moeda_titulo     : Invoice currency
-- taxa_titulo      : Exchange rate
-- valor_parcela    : Remaining amount on this installment
-- invoice_id       : Invoice PK (used internally by the package)
-- org_id           : Operating unit ID
-- =============================================================================
