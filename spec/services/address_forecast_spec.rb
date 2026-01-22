require 'rails_helper'

RSpec.describe AddressForecast do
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

  let(:lookup_result) do
    ForecastLookup::Result.new(forecast: forecast, zip_code: "10001", units: "fahrenheit", cached: false)
  end

  before do
    Rails.cache.clear
  end

  describe '#call' do
    context 'with valid address' do
      before do
        stub_request(:get, ApiUrls::NOMINATIM_URL)
          .with(query: hash_including({}))
          .to_return(
            status: 200,
            body: [ {
              lat: "40.7127281",
              lon: "-74.0060152",
              display_name: "New York, NY, USA",
              address: { city: "New York", postcode: "10001" }
            } ].to_json,
            headers: { 'Content-Type' => 'application/json' }
          )

        stub_request(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including({}))
          .to_return(
            status: 200,
            body: {
              latitude: 40.7,
              longitude: -74.0,
              current: { temperature_2m: 45.0, relative_humidity_2m: 65, apparent_temperature: 42.0, weather_code: 3 },
              daily: { time: [ "2026-01-21" ], weather_code: [ 3 ], temperature_2m_max: [ 50.0 ], temperature_2m_min: [ 35.0 ] }
            }.to_json,
            headers: { 'Content-Type' => 'application/json' }
          )
      end

      it 'returns forecast result', :aggregate_failures do
        result = described_class.new(address: "New York, NY").call

        expect(result).to be_a(AddressForecast::Result)
        expect(result.forecast.current_temp).to eq(45)
        expect(result.zip_code).to eq("10001")
      end

      it 'passes units to the weather service' do
        described_class.new(address: "New York, NY", units: "celsius").call

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "celsius"))
      end
    end

    context 'with blank address' do
      it 'raises Error' do
        expect { described_class.new(address: "").call }
          .to raise_error(AddressForecast::Error, "Please enter an address")
      end
    end

    context 'with invalid address' do
      before do
        stub_request(:get, ApiUrls::NOMINATIM_URL)
          .with(query: hash_including({}))
          .to_return(status: 200, body: "[]", headers: { 'Content-Type' => 'application/json' })
      end

      it 'raises Error' do
        expect { described_class.new(address: "xyznotaplace").call }
          .to raise_error(AddressForecast::Error, "Couldn't find that address")
      end
    end

    context 'with weather API error' do
      before do
        stub_request(:get, ApiUrls::NOMINATIM_URL)
          .with(query: hash_including({}))
          .to_return(
            status: 200,
            body: [ { lat: "40.7", lon: "-74.0", address: { city: "New York", postcode: "10001" } } ].to_json,
            headers: { 'Content-Type' => 'application/json' }
          )

        stub_request(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including({}))
          .to_return(status: 500, body: "Error")
      end

      it 'raises Error with API message' do
        expect { described_class.new(address: "New York").call }
          .to raise_error(AddressForecast::Error, "Weather data unavailable")
      end
    end
  end
end
