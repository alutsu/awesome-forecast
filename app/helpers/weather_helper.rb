module WeatherHelper
  OWM_ICON_BASE = "https://openweathermap.org/img/wn".freeze

  def weather_icon_url(icon_code, size: "2x")
    "#{OWM_ICON_BASE}/#{icon_code}@#{size}.png"
  end
end
