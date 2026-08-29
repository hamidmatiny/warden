require "socket"
require "neo4j/driver"

module Graph
  # neo4j-ruby-driver 4.4's InternalTransaction#run is (query, **parameters).
  # Callers (and the official Java API) pass run(query, hash). Splat the hash.
  class StatementRunner
    def initialize(inner)
      @inner = inner
    end

    def run(query, parameters = nil, **kwargs)
      params = (parameters || {}).merge(kwargs).transform_keys(&:to_sym)
      @inner.run(query, **params)
    end

    def method_missing(name, ...)
      @inner.public_send(name, ...)
    end

    def respond_to_missing?(name, include_private = false)
      @inner.respond_to?(name, include_private)
    end
  end

  class Client
    class << self
      def driver
        @driver ||= Neo4j::Driver::GraphDatabase.driver(
          Warden::Neo4jConfig::URL,
          Neo4j::Driver::AuthTokens.basic(
            Warden::Neo4jConfig::USERNAME,
            Warden::Neo4jConfig::PASSWORD
          )
        )
      end

      def write(&block)
        with_adapted_session(:execute_write, :write_transaction, &block)
      end

      def read(&block)
        with_adapted_session(:execute_read, :read_transaction, &block)
      end

      def available?
        host, port = bolt_endpoint
        Socket.tcp(host, port, connect_timeout: 1, &:close)
        read { |tx| tx.run("RETURN 1 AS ok").single }
        true
      rescue StandardError
        false
      end

      def close
        return unless defined?(@driver) && @driver

        @driver.close
        @driver = nil
      end

      private

      def with_adapted_session(execute_name, legacy_name, &block)
        with_session do |session|
          runner = ->(tx) { block.call(StatementRunner.new(tx)) }
          if session.respond_to?(execute_name)
            session.public_send(execute_name, &runner)
          elsif session.respond_to?(legacy_name)
            session.public_send(legacy_name, &runner)
          else
            runner.call(session)
          end
        end
      end

      def with_session
        session = driver.session
        yield session
      ensure
        session.close if session.respond_to?(:close)
      end

      def bolt_endpoint
        raw = Warden::Neo4jConfig::URL.to_s.sub(%r{\A\w+://}, "")
        host, port = raw.split(":", 2)
        [host, Integer(port)]
      end
    end
  end
end
