class ForecastLookup
  CACHE_TTL = 30.minutes

  Result = Data.define(:forecast, :zip_code, :units, :cached)

  def initialize(weather_service: WeatherService.new)
    @weather = weather_service
  end

  def call(lat:, lon:, zip_code:, location_name: nil, units: "fahrenheit")
    cache_key = "forecast/#{zip_code}/#{units}"
    was_cached = Rails.cache.exist?(cache_key)

    forecast = Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
      @weather.fetch_by_coordinates(lat, lon, location_name:, units:)
    end

    Result.new(forecast:, zip_code:, units:, cached: was_cached)
  end
end
