# Solution Overview – Oracle EBS WebADI Mass AP Priority Update

## The Problem

The AP finance team managed thousands of open invoices across multiple business units. Payment priorities had to be adjusted constantly based on cash flow decisions — but Oracle EBS only allowed changes one invoice at a time through the standard UI.

This generated **daily support tickets** for the ERP team and consumed hours of the finance team's time every week.

---

## The Solution Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        USER (Finance Team)                       │
└────────────────────────────┬────────────────────────────────────┘
                             │
                    Opens WebADI Integrator
                         XXAP_PRI
                             │
                ┌────────────▼────────────┐
                │  Selects Filter:         │
                │  • Organization          │
                │  • Payment Group         │
                │  • Period (30/60/90/120d)│
                └────────────┬────────────┘
                             │
              Queries XXAP_ABERTO_WEBADI_VW
                             │
                ┌────────────▼────────────┐
                │   Excel Downloads with   │
                │   Open Installments      │
                │   (pre-populated)        │
                └────────────┬────────────┘
                             │
              User edits PRIORIDADE column
                             │
                ┌────────────▼────────────┐
                │   Upload Excel back      │
                │   via WebADI             │
                └────────────┬────────────┘
                             │
         XXAP_WEBADI_PRIORIDADE_PKB validates & updates
                             │
                ┌────────────▼────────────┐
                │  AP_PAYMENT_SCHEDULES_ALL│
                │  updated in bulk         │
                └─────────────────────────┘
```

---

## WebADI Integrator Configuration

| Parameter | Value |
|---|---|
| Integrator Code | `XXAP_PRI` |
| Integrator Name | ABRL - AP - Alteração de Prioridade de Títulos em Aberto |
| Application | Payables (200) |
| Source View | `XXAP_ABERTO_WEBADI_VW` |
| WebADI URL param | `bne:page=BneCreateDoc&bne:integrator=20003:XXAP_PRI_XINTG` |

---

## Lookup Configuration (ABRL_AP_WEBADI_INFORMACOES)

The lookup `ABRL_AP_WEBADI_INFORMACOES` controls which payment groups and priority codes are **excluded** from the WebADI download — without requiring any code change.

| Tag | Description | Effect |
|---|---|---|
| `EXCLUIR` + `PRIORIDADE` | Priority codes to hide | e.g. GPS, IMPOSTO, RH FOLHA |
| `EXCLUIR` + `GRUPO_PAGAMENTO` | Payment groups to hide | e.g. FORNECEDOR INTERNACIONAL |

Known excluded priority codes: `14, 20, 24, 31, 32, 51, 54, 69, 87, 95, 97, 12`

---

## Available Filters (Production)

The integrator offered pre-defined filter combinations by organization and payment group, with period options of 30 / 60 / 90 / 120 days:

- DGB Group
- Media Group
- Treelog / Dinap / TEX / ABRIL COM × CLIENTES EDITORES
- Treelog / Dinap / TEX / ABRIL COM × VAREJO
- Treelog / Dinap / TEX / ABRIL COM × TRANSPORTE
- Treelog / Dinap / TEX / ABRIL COM × FORNECEDOR NACIONAL
- Treelog / Dinap / TEX / ABRIL COM × DISTRIBUIDORES
- Treelog / Dinap / TEX / ABRIL COM × JURIDICO
- Treelog / Dinap / TEX / ABRIL COM × SILOG ADIANTAMENTO

---

## Deployment Timeline

| Date | Milestone |
|---|---|
| Dec 16, 2016 | Business requirement received |
| Dec 21, 2016 | MD050 functional spec drafted |
| Dec 29, 2016 | Spec validated by client |
| Jan 4, 2017 | Deployed to homologation (GMUD-6349) |
| Jan 6–9, 2017 | UAT performed by AP finance team |
| Jan 9, 2017 | UAT approved — "Teste realizado. Deu certo." |
| Jan 12, 2017 | Formal acceptance signed |
| Jan 22, 2017 | Deployed to production |
