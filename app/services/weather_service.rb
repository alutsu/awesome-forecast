class WeatherService
  BASE_URL = "https://api.open-meteo.com/v1"

  class ApiError < StandardError; end

  Forecast = Data.define(:current_temp, :feels_like, :high, :low, :humidity, :description, :icon, :location, :daily)
  DayForecast = Data.define(:date, :high, :low, :description, :icon)

  WMO_CODES = {
    0 => [ "Clear sky", "01d" ],
    1 => [ "Mainly clear", "02d" ],
    2 => [ "Partly cloudy", "03d" ],
    3 => [ "Overcast", "04d" ],
    45 => [ "Foggy", "50d" ],
    48 => [ "Rime fog", "50d" ],
    51 => [ "Light drizzle", "09d" ],
    53 => [ "Drizzle", "09d" ],
    55 => [ "Dense drizzle", "09d" ],
    61 => [ "Light rain", "10d" ],
    63 => [ "Rain", "10d" ],
    65 => [ "Heavy rain", "10d" ],
    71 => [ "Light snow", "13d" ],
    73 => [ "Snow", "13d" ],
    75 => [ "Heavy snow", "13d" ],
    80 => [ "Light showers", "09d" ],
    81 => [ "Showers", "09d" ],
    82 => [ "Heavy showers", "09d" ],
    95 => [ "Thunderstorm", "11d" ],
    96 => [ "Thunderstorm with hail", "11d" ],
    99 => [ "Heavy thunderstorm", "11d" ]
  }.freeze

  def initialize
    @conn = Faraday.new(url: BASE_URL) do |f|
      f.request :json
      f.response :json
    end
  end

  def fetch_by_coordinates(lat, lon, location_name: nil, units: "fahrenheit")
    response = @conn.get("forecast") do |req|
      req.params = {
        latitude: lat,
        longitude: lon,
        current: "temperature_2m,relative_humidity_2m,apparent_temperature,weather_code",
        daily: "weather_code,temperature_2m_max,temperature_2m_min",
        temperature_unit: units,
        forecast_days: 5,
        timezone: "auto"
      }
    end

    raise ApiError, "Weather data unavailable" unless response.success?

    parse_response(response.body, location_name)
  end

  private

  def parse_response(data, location_name)
    current = data["current"]
    daily = data["daily"]
    code = current["weather_code"]
    desc, icon = WMO_CODES[code] || [ "Unknown", "01d" ]

    Forecast.new(
      current_temp: current["temperature_2m"].round,
      feels_like: current["apparent_temperature"].round,
      high: daily["temperature_2m_max"][0].round,
      low: daily["temperature_2m_min"][0].round,
      humidity: current["relative_humidity_2m"],
      description: desc,
      icon: icon,
      location: location_name || "#{data['latitude']}, #{data['longitude']}",
      daily: parse_daily(daily)
    )
  end

  def parse_daily(daily)
    daily["time"].each_with_index.map do |date_str, i|
      code = daily["weather_code"][i]
      desc, icon = WMO_CODES[code] || [ "Unknown", "01d" ]

      DayForecast.new(
        date: Date.parse(date_str),
        high: daily["temperature_2m_max"][i].round,
        low: daily["temperature_2m_min"][i].round,
        description: desc,
        icon: icon
      )
    end
  end
end
