# Entity relationship diagram

```mermaid
erDiagram
  USERS ||--o{ MEASUREMENT_PROFILES : has
  USERS ||--o{ ORDERS : places
  TAILORS ||--o{ ORDERS : receives
  TAILORS ||--o{ TAILOR_SERVICES : offers
  MEASUREMENT_PROFILES ||--o{ ORDERS : used_by
  ORDERS ||--o{ ORDER_PHOTOS : includes
  ORDERS ||--o{ ORDER_STATUS_LOG : tracks
```

