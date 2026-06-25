# frozen_string_literal: true

$LOAD_PATH.unshift(File.join(__dir__, 'lib'))

require 'grpc'
require 'securerandom'
require_relative 'lib/chat_services_pb'
require_relative 'lib/chat_service_impl'

PORT = ENV.fetch('PORT', '50051')

def main
  server = GRPC::RpcServer.new
  server.add_insecure_port("0.0.0.0:#{PORT}")
  server.handle(Chat::ChatServiceImpl.new)

  puts "gRPC Chat Server running on port #{PORT}..."
  server.run_till_terminated_or_interrupted([1, 'int', 'TERM'])
end

main
