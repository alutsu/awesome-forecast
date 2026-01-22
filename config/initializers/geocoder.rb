Geocoder.configure(
  timeout: 5,
  lookup: :nominatim,
  units: :mi,
  http_headers: { "User-Agent" => "AwesomeForecast/1.0" }
)
