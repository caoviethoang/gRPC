# frozen_string_literal: true

$LOAD_PATH.unshift(File.join(__dir__, 'lib'))

require 'securerandom'
require 'grpc_web'
require 'rack/cors'
require_relative 'lib/chat_services_pb'
require_relative 'lib/chat_service_impl'

# CORS headers so the React dev server can call this BFF
use Rack::Cors do
  allow do
    origins '*'
    resource '/*',
             headers: :any,
             methods: %i[get post put patch delete options head],
             expose: ['grpc-status', 'grpc-message', 'grpc-encoding', 'grpc-accept-encoding']
  end
end

# Mount gRPC-Web handlers inline (no separate gRPC process needed)
GRPCWeb.handle(Chat::ChatServiceImpl)

run GRPCWeb.rack_app
