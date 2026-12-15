%dw 2.0
import toString from dw::util::Coercions
output application/json
var amountArs = attributes.queryParams.amount as Number
var rate = Mule::p("fx.usdRate") as Number
---
{
  amountArs: amountArs,
  rate: rate,
  amountUsd: toString(amountArs / rate, "0.00", "US", "HALF_UP") as Number,
  timestamp: (now() >> "UTC") as String {format: "uuuu-MM-dd'T'HH:mm:ss'Z'"}
}
