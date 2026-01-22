require "rails_helper"

RSpec.describe WeatherHelper, type: :helper do
  describe "#weather_icon_url" do
    it "returns OpenWeatherMap icon URL with default 2x size" do
      url = helper.weather_icon_url("01d")
      expect(url).to eq("https://openweathermap.org/img/wn/01d@2x.png")
    end

    it "accepts custom size parameter" do
      url = helper.weather_icon_url("10d", size: "4x")
      expect(url).to eq("https://openweathermap.org/img/wn/10d@4x.png")
    end

    it "works with all standard icon codes", :aggregate_failures do
      codes = %w[ 01d 02d 03d 04d 09d 10d 11d 13d 50d ]
      codes.each do |code|
        url = helper.weather_icon_url(code)
        expect(url).to include(code)
        expect(url).to start_with("https://openweathermap.org/img/wn/")
      end
    end
  end
end
