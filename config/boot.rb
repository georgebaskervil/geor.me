# frozen_string_literal: true

ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
# iodine 0.8 preloads this file via a relative path ("config/boot.rb"), which defeats
# bootsnap's cache-dir inference (it looks for a "/config/" caller frame) and crashes boot.
ENV["BOOTSNAP_CACHE_DIR"] ||= File.expand_path("../tmp/cache", __dir__)
require "bootsnap/setup" # Speed up boot time by caching expensive operations.
