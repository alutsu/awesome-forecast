require 'rails_helper'

RSpec.describe WeatherService do
  let(:service) { described_class.new }

  describe '#fetch_by_coordinates' do
    let(:lat) { 40.7128 }
    let(:lon) { -74.0060 }

    let(:api_response) do
      {
        latitude: lat,
        longitude: lon,
        current: {
          temperature_2m: 45.5,
          relative_humidity_2m: 65,
          apparent_temperature: 42.0,
          weather_code: 3
        },
        daily: {
          time: [ "2026-01-21", "2026-01-22", "2026-01-23", "2026-01-24", "2026-01-25" ],
          weather_code: [ 3, 61, 0, 2, 45 ],
          temperature_2m_max: [ 50.0, 48.0, 55.0, 52.0, 49.0 ],
          temperature_2m_min: [ 35.0, 38.0, 40.0, 37.0, 36.0 ]
        }
      }
    end

    context 'with successful API response' do
      before do
        stub_request(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including({}))
          .to_return(status: 200, body: api_response.to_json, headers: { 'Content-Type' => 'application/json' })
      end

      it 'returns a Forecast with current conditions', :aggregate_failures do
        result = service.fetch_by_coordinates(lat, lon, location_name: "New York")

        expect(result).to be_a(WeatherService::Forecast)
        expect(result.current_temp).to eq(46)
        expect(result.feels_like).to eq(42)
        expect(result.humidity).to eq(65)
        expect(result.description).to eq("Overcast")
        expect(result.location).to eq("New York")
      end

      it 'returns a Forecast with daily forecasts', :aggregate_failures do
        result = service.fetch_by_coordinates(lat, lon)

        expect(result.daily.length).to eq(5)
        expect(result.daily.first.high).to eq(50)
        expect(result.daily.first.low).to eq(35)
      end

      it 'uses fahrenheit by default' do
        service.fetch_by_coordinates(lat, lon)

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "fahrenheit"))
      end

      it 'accepts celsius units' do
        service.fetch_by_coordinates(lat, lon, units: "celsius")

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "celsius"))
      end
    end

    context 'with API error' do
      before do
        stub_request(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including({}))
          .to_return(status: 500, body: "Internal Server Error")
      end

      it 'raises ApiError' do
        expect { service.fetch_by_coordinates(lat, lon) }
          .to raise_error(WeatherService::ApiError, "Weather data unavailable")
      end
    end
  end
end
