require_relative 'manifest_builder/iiif_service'
require_relative 'manifest_builder/canvas_builder'
require_relative 'manifest_builder/canvas_builder_factory'
require_relative 'manifest_builder/child_manifest_builder_factory'
require_relative 'manifest_builder/composite_builder'
require_relative 'manifest_builder/composite_builder_factory'
require_relative 'manifest_builder/deep_canvas_builder_factory'
require_relative 'manifest_builder/image_builder'
require_relative 'manifest_builder/image_service_builder'
require_relative 'manifest_builder/record_property_builder'
require_relative 'manifest_builder/resource_builder'
require_relative 'manifest_builder/sequence_builder'
require_relative 'manifest_builder/structure_builder'

module IIIFManifest
  class ManifestBuilder
    REQUIRED_COLLECTION_ITEM_PROPERTIES = %w[@id @type label].freeze

    attr_reader :work,
                :builders,
                :top_record_factory
    def initialize(work, builders:, top_record_factory:)
      @work = work
      @builders = builders
      @top_record_factory = top_record_factory
    end

    def apply(collection)
      key = to_h.is_a?(IIIFManifest::Collection) ? 'collections' : 'manifests'
      collection[key] ||= []
      collection[key] << to_h.inner_hash.slice(*collection_item_properties)
      collection
    end

    def to_h
      @to_h ||= builders.new(work).apply(top_record)
    end

    private

    def manifest
      @manifest ||= manifest_builder_class
    end

    def collection_item_properties
      extras = work.respond_to?(:collection_item_properties) ? work.collection_item_properties : []
      REQUIRED_COLLECTION_ITEM_PROPERTIES | extras
    end

    def top_record
      top_record_factory.new
    end
  end
end
