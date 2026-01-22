class AddressForecast
  class Error < StandardError; end

  Result = Data.define(:forecast, :zip_code, :cached)

  def initialize(address:, units: "fahrenheit")
    @address = address
    @units = units
  end

  def call
    raise Error, "Please enter an address" if @address.blank?

    geo = geocode_address
    raise Error, "Couldn't find that address" unless geo

    zip_code = extract_zip(geo)
    location_name = extract_location_name(geo)

    lookup = ForecastLookup.new.call(
      lat: geo.latitude,
      lon: geo.longitude,
      zip_code:,
      location_name:,
      units: @units
    )

    Result.new(
      forecast: lookup.forecast,
      zip_code:,
      cached: lookup.cached
    )
  rescue WeatherService::ApiError => e
    raise Error, e.message
  end

  private

  def geocode_address
    Geocoder.search(@address).first
  end

  def extract_zip(geo)
    geo.postal_code || geo.data.dig("address", "postcode") || geo.coordinates.join(",")
  end

  def extract_location_name(geo)
    address = geo.data["address"] || {}
    address["city"] || address["town"] || address["municipality"] || address["village"] ||
      geo.city || geo.state || geo.country
  end
end
