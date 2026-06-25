# frozen_string_literal: true

require_relative '../lib/chat_services_pb'

module Chat
  class ChatServiceImpl < ChatService::Service
    def initialize
      @subscribers = {}
      @mutex       = Mutex.new
    end

    # Unary: receive a message and broadcast to all subscribers
    def send_message(msg, _call)
      broadcast(msg)
      Chat::Empty.new
    end

    # Server streaming: subscribe and stream messages to this client
    def subscribe(req, call)
      subscriber_id = SecureRandom.uuid
      queue = Queue.new

      @mutex.synchronize { @subscribers[subscriber_id] = queue }

      # Announce join
      join_msg = Chat::ChatMessage.new(
        user:    req.user,
        content: "#{req.user} joined the chat",
        sent_at: Time.now.to_i,
        type:    Chat::MessageType::JOIN
      )
      broadcast(join_msg, except: subscriber_id)

      # Stream messages until client disconnects
      loop do
        msg = queue.pop
        break if msg == :close

        call.remote_send(msg)
      end
    rescue GRPC::Core::CallError, StandardError => e
      warn "Subscriber #{subscriber_id} disconnected: #{e.message}"
    ensure
      @mutex.synchronize { @subscribers.delete(subscriber_id) }

      leave_msg = Chat::ChatMessage.new(
        user:    req.user,
        content: "#{req.user} left the chat",
        sent_at: Time.now.to_i,
        type:    Chat::MessageType::LEAVE
      )
      broadcast(leave_msg)
    end

    private

    def broadcast(msg, except: nil)
      @mutex.synchronize do
        @subscribers.each do |id, queue|
          next if id == except

          queue.push(msg)
        end
      end
    end
  end
end
