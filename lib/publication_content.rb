require 'yaml'

module PublicationContent
  def self.load(path, bibliography)
    sections = YAML.safe_load_file(path, aliases: false)
    raise ArgumentError, 'Publication content must be a nonempty list' unless sections.is_a?(Array) && !sections.empty?

    ids = []
    sections.each do |section|
      unless section.is_a?(Hash) && %w[id label title years].all? { |key| section.key?(key) }
        raise ArgumentError, 'Each publication section needs id, label, title, and years'
      end
      id = section.fetch('id')
      unless id.is_a?(String) && id.match?(/\A[a-z][a-z0-9_-]*\z/) && !ids.include?(id)
        raise ArgumentError, "Invalid or duplicate publication section ID: #{id.inspect}"
      end
      ids << id
      %w[label title].each do |field|
        value = section.fetch(field)
        raise ArgumentError, "#{id}: #{field} must be nonempty text" unless value.is_a?(String) && !value.strip.empty?
      end
      years = section.fetch('years')
      raise ArgumentError, "#{id}: years must be a nonempty mapping" unless years.is_a?(Hash) && !years.empty?
      keys = []
      years.each do |year, entries|
        unless year.is_a?(String) && year.match?(/\A(?:\d{4}|Working)\z/)
          raise ArgumentError, "#{id}: quote year keys, for example '2026'"
        end
        unless entries.is_a?(Array) && !entries.empty?
          raise ArgumentError, "#{id}/#{year}: expected a nonempty list of bibliography keys"
        end
        entries.each do |key|
          unless key.is_a?(String) && bibliography[key]
            raise ArgumentError, "#{id}/#{year}: unknown bibliography key #{key.inspect}"
          end
          raise ArgumentError, "#{id}: duplicate bibliography key #{key}" if keys.include?(key)
          keys << key
        end
      end
    end
    sections
  end
end
