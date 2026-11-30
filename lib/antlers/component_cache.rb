# frozen_string_literal: true

require_relative 'translations'

module Antlers
  # Keeps what a component rendered for a while, so <{ HomeGallery }> renders once and the next renders reuse its HTML
  # without making it again. A component class opts in with cache_seconds, like LowNode's "cache 300". Its HTML is kept
  # by its class and props, the locale and the context an app sets for each request, like the site it came to.
  #
  # A render that reads something only one visitor should see calls ComponentCache.skip!, like reading the logged in
  # user, so it isn't kept. That skips every component around it too, as their HTML holds it.
  module ComponentCache
    MAX_ENTRIES = 1_000

    Entry = Data.define(:html, :expires_at)

    # One component rendering to be kept. It's skipped when something in it calls skip!.
    class Frame
      attr_accessor :skipped
    end

    @entries = {}
    @mutex = Mutex.new

    module_function

    # The component's HTML from the cache or else from the block, kept when its class asks to be.
    def fetch(klass, props, &)
      seconds = klass.cache_seconds if klass.respond_to?(:cache_seconds)
      return yield unless seconds

      key = [klass, props.except(:event), Translations.locale, context]
      cached = entry(key)
      return cached.html if cached

      html, skipped = rendered(&)
      store(key, Entry.new(html:, expires_at: now + seconds)) unless skipped
      html
    end

    # Stops every component rendering now from being kept, as what they render is for one visitor only.
    def skip!
      frames.each { it.skipped = true }
    end

    # Renders the block with what an app keeps components apart by, like the site's host, for this fiber's renders.
    def with_context(*parts)
      previous = context
      Fiber[:antlers_cache_context] = parts
      yield
    ensure
      Fiber[:antlers_cache_context] = previous
    end

    def context
      Fiber[:antlers_cache_context]
    end

    def clear
      @mutex.synchronize { @entries.clear }
    end

    def size
      @mutex.synchronize { @entries.size }
    end

    # The HTML the block renders and whether something in it called skip!.
    def rendered
      frame = Frame.new
      frames.push(frame)
      html = yield
      [html, frame.skipped]
    ensure
      frames.pop
    end

    # This fiber's components rendering now, outermost first. Each fiber has its own, as it renders its own request.
    def frames
      Fiber[:antlers_cache_frames] ||= []
    end

    def entry(key)
      cached = @mutex.synchronize { @entries[key] }
      cached if cached && cached.expires_at > now
    end

    # Keeps an entry, dropping the oldest when full, as entries are kept in the order they were added.
    def store(key, entry)
      @mutex.synchronize do
        @entries.delete(key)
        @entries.shift while @entries.size >= MAX_ENTRIES
        @entries[key] = entry
      end
    end

    def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
