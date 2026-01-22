require 'rails_helper'

RSpec.describe ForecastLookup do
  let(:weather_service) { instance_double(WeatherService) }
  let(:lookup) { described_class.new(weather_service:) }

  let(:forecast) do
    WeatherService::Forecast.new(
      current_temp: 45,
      feels_like: 42,
      high: 50,
      low: 35,
      humidity: 65,
      description: "Overcast",
      icon: "04d",
      location: "New York",
      daily: []
    )
  end

  describe '#call' do
    before do
      allow(weather_service).to receive(:fetch_by_coordinates).and_return(forecast)
      Rails.cache.clear
    end

    it 'returns forecast data', :aggregate_failures do
      result = lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001")

      expect(result.forecast).to eq(forecast)
      expect(result.zip_code).to eq("10001")
    end

    it 'indicates when result is not cached' do
      result = lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001")

      expect(result.cached).to be false
    end

    it 'caches the forecast and indicates cached on second call', :aggregate_failures do
      first_result = lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001")
      expect(first_result.cached).to be false

      second_result = lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001")
      expect(second_result.cached).to be true
      expect(weather_service).to have_received(:fetch_by_coordinates).once
    end

    it 'caches separately by zip code' do
      lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001")
      lookup.call(lat: 34.0, lon: -118.2, zip_code: "90210")

      expect(weather_service).to have_received(:fetch_by_coordinates).twice
    end

    it 'caches separately by units' do
      lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001", units: "fahrenheit")
      lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001", units: "celsius")

      expect(weather_service).to have_received(:fetch_by_coordinates).twice
    end

    it 'passes units to weather service' do
      lookup.call(lat: 40.7, lon: -74.0, zip_code: "10001", units: "celsius")

      expect(weather_service).to have_received(:fetch_by_coordinates)
        .with(40.7, -74.0, location_name: nil, units: "celsius")
    end
  end
end
