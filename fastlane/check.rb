# Shows how fastlane reads the screenshots: language, file and the display each size belongs to.
require 'fastlane'
require 'deliver'
shots = Deliver::Loader.load_app_screenshots('/in/screenshots', false)
shots.each { |s| puts "#{s.language}  #{File.basename(s.path)}  #{s.display_type || 'UNKNOWN SIZE'}" }
abort 'No screenshots found' if shots.empty?
abort 'The store has no display of this size' if shots.any? { |s| s.display_type.nil? }
puts "#{shots.size} screenshots"
