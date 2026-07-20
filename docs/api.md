# API overview

Interactive OpenAPI documentation is generated at `/docs`. All list endpoints use `page` and `page_size`. Main resources are `/api/v1/auth`, `/users`, `/tailors`, `/measurements`, `/orders`, and `/measurements/estimate`.

The estimation endpoint accepts multipart `front`, `side`, and `height_cm`. A low-quality response includes `retake_required: true` and should not be saved as a profile.
