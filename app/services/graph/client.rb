require "socket"
require "neo4j/driver"

module Graph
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
        with_session do |session|
          if session.respond_to?(:execute_write)
            session.execute_write(&block)
          elsif session.respond_to?(:write_transaction)
            session.write_transaction(&block)
          else
            block.call(session)
          end
        end
      end

      def read(&block)
        with_session do |session|
          if session.respond_to?(:execute_read)
            session.execute_read(&block)
          elsif session.respond_to?(:read_transaction)
            session.read_transaction(&block)
          else
            block.call(session)
          end
        end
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
