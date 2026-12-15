module IIIFManifest
  module V3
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
        return manifest_builder.new(work) unless collection?(work)
        collection_manifest_builder.new(IIIFManifest::IIIFCollection.new(work))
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
end
