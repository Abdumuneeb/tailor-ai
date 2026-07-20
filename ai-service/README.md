# AI measurement service

The service accepts front and side JPEG/PNG photos plus height in centimetres at `POST /v1/measurements/estimate`. It returns draft measurements and a quality flag.

Install `requirements.txt`, run `uvicorn app.main:app --port 8001`, and test with `pytest`. The geometry unit tests do not require a camera or server. This estimator is an MVP calibration model and must be validated against real tape measurements before production use.

On Windows, `./run_local.ps1` starts the service on port 8001 using the repository virtual environment. Poor visibility, missing landmarks, implausible framing, or an incorrect side orientation returns `retake_required: true` instead of measurements.
