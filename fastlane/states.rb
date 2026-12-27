# Compares every screenshot in the store with the file that was sent, by checksum, and prints its state.
# Fails when a file did not arrive, is not the one that was sent, or was refused by the store.
require 'digest'
require 'fastlane'
require 'spaceship'
C = Spaceship::ConnectAPI
C.token = C::Token.from_json_file('/key.json')
app = C::App.find(ENV.fetch('APP_IDENTIFIER')) or abort 'The app is not in App Store Connect'
version = app.get_edit_app_store_version(platform: C::Platform.map(ENV.fetch('PLATFORM'))) or abort 'The app has no version open for editing'
sent = Dir['/in/screenshots/*/*.png'].to_h { |f| [[File.basename(File.dirname(f)), File.basename(f)], Digest::MD5.file(f).hexdigest] }
languages = sent.keys.map(&:first).uniq
problems = []
processing = 0
version.get_app_store_version_localizations.each do |l|
  l.get_app_screenshot_sets.each do |set|
    set.app_screenshots.each do |s|
      state = (s.asset_delivery_state || {})['state']
      line = "#{l.locale}  #{set.screenshot_display_type}  #{s.file_name}  #{state}"
      # The upload replaces only the languages of the export; the others keep what they had.
      next puts("#{line}  language not in this export") unless languages.include?(l.locale)
      same = sent.delete([l.locale, s.file_name]) == s.source_file_checksum
      puts "#{line}  #{same ? 'same file' : 'NOT the file sent'}"
      problems << "not the file sent: #{l.locale}/#{s.file_name}" unless same
      case state
      when 'COMPLETE' then next
      when 'UPLOAD_COMPLETE' then processing += 1
      else problems << "state #{state || 'unknown'}: #{l.locale}/#{s.file_name}"
      end
    end
  end
end
problems.concat(sent.keys.map { |k| "not in the store: #{k.join('/')}" })
puts "The store is still processing #{processing}, look at the version page in a minute" if processing.positive?
abort "Problems:\n  #{problems.join("\n  ")}" unless problems.empty?
