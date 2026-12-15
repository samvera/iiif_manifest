module IIIFManifest
  class ManifestBuilder
    class ChildManifestBuilderFactory
      attr_reader :child_manifest_builder, :child_collection_builder, :composite_builder
      def initialize(child_manifest_builder:, composite_builder:, child_collection_builder: nil)
        @child_manifest_builder = child_manifest_builder
        @child_collection_builder = child_collection_builder
        @composite_builder = composite_builder
      end

      def new(work)
        composite_builder.new(
          *work.work_presenters.map do |work_presenter|
            builder_for(work_presenter).new(work_presenter)
          end
        )
      end

      private

      def builder_for(work_presenter)
        return child_collection_builder if child_collection_builder && work_presenter.try(:collection?)
        child_manifest_builder
      end
    end
  end
end
