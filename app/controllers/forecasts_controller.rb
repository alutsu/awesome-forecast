class ForecastsController < ApplicationController
  def index
  end

  def show
    @address = params[:address]
    @units = params[:units].presence_in(%w[celsius fahrenheit]) || "fahrenheit"

    result = AddressForecast.new(address: @address, units: @units).call
    @forecast = result.forecast
    @zip_code = result.zip_code
    @cached = result.cached
  rescue AddressForecast::Error => e
    @error = e.message
    render :error
  end
end
