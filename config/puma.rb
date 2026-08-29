threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

port ENV.fetch("PORT", 9400)

plugin :tmp_restart

pidfile ENV["PIDFILE"] if ENV["PIDFILE"]
