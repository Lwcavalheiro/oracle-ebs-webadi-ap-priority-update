# Oracle EBS – Mass AP Invoice Priority Update via WebADI & Excel

## 📋 Overview

This project documents a **custom Oracle EBS solution** built for the Accounts Payable (AP) module that enables the finance team to **update payment priorities for hundreds of open invoices at once** using a simple Excel spreadsheet integrated with Oracle WebADI.

Before this solution, the finance team had to open each invoice individually inside Oracle EBS to change its payment priority — a slow, error-prone, and repetitive process that generated daily support tickets.

After this solution, the user selects a filter (organization + payment group), downloads a pre-populated Excel spreadsheet with all open invoice installments, edits the priority column, and uploads it back — updating all records in bulk in seconds.

---

## 🎯 Business Problem

The AP finance team at a large Brazilian media and publishing enterprise (one of the largest in Latin America at the time) managed thousands of open invoices across multiple business units and vendor groups.

Payment priorities had to be adjusted frequently based on cash flow decisions. However, Oracle EBS only allowed priority changes one invoice at a time through the standard UI — leading to:

- Repetitive manual work (300–1000 priority changes per week estimated)
- Daily internal support tickets requesting priority updates
- Risk of human error during individual updates
- Delayed financial closing due to AP bottlenecks

---

## ✅ Solution

A custom **Oracle WebADI integrator** (`XXAP_PRI`) backed by a **PL/SQL package** and a **custom SQL View** (`XXAP_ABERTO_WEBADI_VW`) that:

1. Exposes open AP invoice installments filtered by **organization + payment group**
2. Allows the user to download the data into Excel via WebADI
3. Lets the user edit the `PAYMENT_PRIORITY` column directly in Excel
4. Uploads the changes back to Oracle EBS in bulk via the WebADI integrator
5. The PL/SQL package validates and applies the updates to `AP_PAYMENT_SCHEDULES_ALL`

---

## 🔧 Module & Technology

| Component | Detail |
|---|---|
| **ERP System** | Oracle EBS R12 |
| **Module** | Accounts Payable (AP) |
| **Feature** | Oracle WebADI (Web Applications Desktop Integrator) |
| **Custom Objects** | View, PL/SQL Package, Lookup, WebADI Integrator, Menu Function |
| **Integration** | Excel ↔ Oracle EBS via WebADI |
| **Language** | PL/SQL, SQL |

---

## 🗂️ Project Structure

```
oracle-webadi-ap-priority/
│
├── README.md
│
├── sql/
│   └── XXAP_ABERTO_WEBADI_VW.sql       # Custom view: open AP installments
│
├── workflow/
│   └── solution-overview.md            # End-to-end flow description
│
└── docs/
    └── setup-guide.md                  # Configuration and deployment guide
```

---

## ⚙️ Core SQL View

The view `XXAP_ABERTO_WEBADI_VW` exposes open invoice installments with dynamic exclusion filters controlled via Oracle Lookup (`ABRL_AP_WEBADI_INFORMACOES`):

```sql
SELECT hou.name                      organizacao
      ,apsa.due_date                 data_vencimento
      ,aia.pay_group_lookup_code     grupo_pagamento
      ,asu.vendor_name               fornecedor
      ,aia.invoice_num               num_nf
      ,aia.invoice_amount            valor_nf
      ,aia.invoice_date              data_nf
      ,apsa.payment_num              parcela
      ,apsa.payment_priority         prioridade
      ,aia.invoice_currency_code     moeda_titulo
      ,aia.exchange_rate             taxa_titulo
      ,NVL(apsa.amount_remaining, 0) valor_parcela
      ,aia.invoice_id
      ,aia.org_id
  FROM ap_invoices_all          aia
      ,ap_suppliers             asu
      ,ap_payment_schedules_all apsa
      ,hr_operating_units       hou
 WHERE aia.invoice_id              = apsa.invoice_id
   AND aia.vendor_id               = asu.vendor_id
   AND aia.org_id                  = hou.organization_id
   AND aia.cancelled_date          IS NULL
   AND apsa.payment_status_flag   <> 'Y'
   AND APSA.payment_priority NOT IN (
         SELECT lookup_code
           FROM fnd_lookup_values
          WHERE lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
            AND description  = 'PRIORIDADE'
            AND enabled_flag = 'Y'
            AND tag          = 'EXCLUIR'
            AND language     = 'PTB')
   AND AIA.pay_group_lookup_code NOT IN (
         SELECT lookup_code
           FROM fnd_lookup_values
          WHERE lookup_type  = 'ABRL_AP_WEBADI_INFORMACOES'
            AND description  = 'GRUPO_PAGAMENTO'
            AND enabled_flag = 'Y'
            AND tag          = 'EXCLUIR'
            AND language     = 'PTB')
```

### Key Filter Logic

| Filter | Description |
|---|---|
| `cancelled_date IS NULL` | Excludes cancelled invoices |
| `payment_status_flag <> 'Y'` | Only unpaid installments |
| Lookup `EXCLUIR / PRIORIDADE` | Dynamically excludes priority codes from WebADI |
| Lookup `EXCLUIR / GRUPO_PAGAMENTO` | Dynamically excludes payment groups from WebADI |

---

## 🔄 End-to-End Flow

```
User opens WebADI integrator (XXAP_PRI)
        ↓
Selects filter: Organization + Payment Group
        ↓
Oracle queries XXAP_ABERTO_WEBADI_VW
        ↓
Data downloads into Excel spreadsheet
        ↓
User edits PAYMENT_PRIORITY column in Excel
        ↓
User uploads Excel back via WebADI
        ↓
PL/SQL package XXAP_WEBADI_PRIORIDADE_PKB validates & applies updates
        ↓
AP_PAYMENT_SCHEDULES_ALL updated in bulk
```

---

## 📦 Custom Objects Deployed

| Object | Type | Description |
|---|---|---|
| `XXAP_ABERTO_WEBADI_VW` | Database View | Exposes open AP installments for WebADI |
| `XXAP_WEBADI_PRIORIDADE_PKS` | PL/SQL Package Spec | Package specification |
| `XXAP_WEBADI_PRIORIDADE_PKB` | PL/SQL Package Body | Validation and bulk update logic |
| `ABRL_AP_WEBADI_INFORMACOES` | Oracle Lookup | Controls excluded priorities and payment groups |
| `XXAP_PRI` | WebADI Integrator | Excel integration definition |
| `ABRL_AP_CUSTOMIZACOES` | EBS Menu | User navigation entry point |

---

## 🚀 Business Impact

- Eliminated daily AP support tickets for priority changes
- Enabled mass updates of hundreds of installments in a single Excel upload
- Reduced manual effort from ~2–5 min per invoice to seconds per batch
- Improved AP closing speed and reduced human error
- Fully configurable exclusion rules via Oracle Lookup — no code change required

---

## ⚠️ Notes

- WebADI requires Internet Explorer (IE) or a compatible browser for the ActiveX Excel integration in Oracle EBS R12. Browser security zone configuration is required.
- Exclusion rules (payment groups and priorities to hide) are managed via the `ABRL_AP_WEBADI_INFORMACOES` lookup — no redeployment needed to add/remove filters.
- Solution was homologated and accepted by the AP finance team and deployed to production in January 2017.

---

## 📄 License

Internal enterprise solution. Shared for portfolio and knowledge purposes.
