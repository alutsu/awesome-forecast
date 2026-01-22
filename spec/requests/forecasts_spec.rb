require 'rails_helper'

RSpec.describe "Forecasts", type: :request do
  describe "GET /forecasts" do
    it "renders the index page" do
      get forecasts_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Weather Forecast")
    end
  end

  describe "GET /forecast" do
    let(:api_response) do
      {
        latitude: 40.7,
        longitude: -74.0,
        current: {
          temperature_2m: 45.0,
          relative_humidity_2m: 65,
          apparent_temperature: 42.0,
          weather_code: 3
        },
        daily: {
          time: [ "2026-01-21" ],
          weather_code: [ 3 ],
          temperature_2m_max: [ 50.0 ],
          temperature_2m_min: [ 35.0 ]
        }
      }
    end

    before do
      stub_request(:get, ApiUrls::OPEN_METEO_URL)
        .with(query: hash_including({}))
        .to_return(status: 200, body: api_response.to_json, headers: { 'Content-Type' => 'application/json' })

      stub_request(:get, ApiUrls::NOMINATIM_URL)
        .with(query: hash_including({}))
        .to_return(
          status: 200,
          body: [ {
            lat: "40.7127281",
            lon: "-74.0060152",
            display_name: "New York, NY, USA",
            address: { city: "New York", postcode: "10001", state: "New York" }
          } ].to_json,
          headers: { 'Content-Type' => 'application/json' }
        )

      Rails.cache.clear
    end

    context "with valid address" do
      it "returns forecast data", :aggregate_failures do
        get forecast_path, params: { address: "New York, NY" }

        expect(response).to have_http_status(:success)
        expect(response.body).to include("45°")
      end

      it "shows live indicator on first request" do
        get forecast_path, params: { address: "New York, NY" }

        expect(response.body).to include("live")
      end

      it "shows cached indicator on second request", :aggregate_failures do
        get forecast_path, params: { address: "New York, NY" }
        get forecast_path, params: { address: "New York, NY" }

        expect(response).to have_http_status(:success)
        expect(response.body).to include("cached")
      end
    end

    context "with units parameter" do
      it "defaults to fahrenheit" do
        get forecast_path, params: { address: "New York, NY" }

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "fahrenheit"))
      end

      it "accepts celsius" do
        get forecast_path, params: { address: "New York, NY", units: "celsius" }

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "celsius"))
      end

      it "ignores invalid units and uses fahrenheit" do
        get forecast_path, params: { address: "New York, NY", units: "kelvin" }

        expect(WebMock).to have_requested(:get, ApiUrls::OPEN_METEO_URL)
          .with(query: hash_including("temperature_unit" => "fahrenheit"))
      end
    end

    context "with missing address" do
      it "shows error message" do
        get forecast_path, params: { address: "" }

        expect(response.body).to include("Please enter an address")
      end
    end

    context "with invalid address" do
      before do
        stub_request(:get, ApiUrls::NOMINATIM_URL)
          .with(query: hash_including({}))
          .to_return(status: 200, body: "[]", headers: { 'Content-Type' => 'application/json' })
      end

      it "shows error message" do
        get forecast_path, params: { address: "xyznotaplace123" }

        expect(response.body).to match(/Couldn.*t find that address/)
      end
    end
  end
end
