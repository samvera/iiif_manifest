module IIIFManifest
  class ManifestFactory
    class << self
      def new(work, manifest_service_locator: ManifestServiceLocator)
        super(manifest_service_locator).new(work)
      end
    end

    delegate :collection_manifest_builder, :manifest_builder, :sammelband_manifest_builder,
             to: :manifest_service_locator
    attr_reader :manifest_service_locator

    def initialize(manifest_service_locator)
      @manifest_service_locator = manifest_service_locator
    end

    def new(work)
      return collection_manifest_builder.new(IIIFCollection.new(work)) if collection?(work)
      return manifest_builder.new(work) if work.work_presenters.empty?
      sammelband_manifest_builder.new(work)
    end

    private

    def collection?(work)
      return true if work.try(:collection?)
      !work.work_presenters.empty? && work.file_set_presenters.empty? && !sammelband?(work)
    end

    def sammelband?(work)
      work.respond_to?(:sammelband?) && work.sammelband?
    end
  end
end
