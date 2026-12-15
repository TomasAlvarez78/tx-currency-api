%dw 2.0
output application/json
---
{
  error: {
    code: "INVALID_AMOUNT",
    message: "The amount query parameter is required and must be a number greater than zero, using a dot as decimal separator.",
    correlationId: correlationId,
    timestamp: (now() >> "UTC") as String {format: "uuuu-MM-dd'T'HH:mm:ss'Z'"}
  }
}
