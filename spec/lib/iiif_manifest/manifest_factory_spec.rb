# frozen_string_literal: true
require 'spec_helper'

RSpec.describe IIIFManifest::ManifestFactory do
  subject { described_class.new(book_presenter) }

  let(:presenter_class) { Book }
  let(:book_presenter) { presenter_class.new('book-77') }

  before do
    class Book
      def initialize(id)
        @id = id
      end

      def description
        'a brief description'
      end

      def file_set_presenters
        []
      end

      def work_presenters
        []
      end

      def manifest_url
        "http://test.host/books/#{@id}/manifest"
      end

      def ranges
        @ranges ||=
          [
            IIIFManifest::ManifestRange.new(
              label: 'Table of Contents',
              ranges: [
                IIIFManifest::ManifestRange.new(label: 'Chapter 1', file_set_presenters: [])
              ]
            )
          ]
      end
    end

    class DisplayImagePresenter
      def id
        'test-22'
      end

      def display_image
        IIIFManifest::DisplayImage.new(id, width: 100, height: 100, format: 'image/jpeg')
      end
    end
  end

  after do
    Object.send(:remove_const, :DisplayImagePresenter)
    Object.send(:remove_const, :Book)
  end

  describe '#to_h' do
    let(:result) { subject.to_h }
    let(:json_result) { JSON.parse(subject.to_h.to_json) }

    it 'has a label' do
      expect(result.label).to eq book_presenter.to_s
    end
    it 'has an ID' do
      expect(result['@id']).to eq 'http://test.host/books/book-77/manifest'
    end

    context 'when there are no files' do
      it 'returns no sequences' do
        expect(result['sequences']).to eq nil
      end
    end

    context 'when there is a fileset' do
      let(:file_presenter) { DisplayImagePresenter.new }

      it 'returns a sequence' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])

        result
      end
      it 'builds a structure if it can' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])
        allow(book_presenter.ranges[0].ranges[0]).to receive(:file_set_presenters).and_return([file_presenter])

        expect(result['structures'].length).to eq 2
        structure = result['structures'].first
        expect(structure['label']).to eq 'Table of Contents'
        expect(structure['viewingHint']).to eq 'top'
        expect(structure['canvases']).to be_blank
        expect(structure['ranges'].length).to eq 1
        expect(structure['ranges'][0]).not_to eq structure['@id']

        sub_range = result['structures'].last
        expect(sub_range['ranges']).to be_blank
        expect(sub_range['canvases'].length).to eq 1
      end
    end

    context 'when there is a no sequence_rendering method' do
      let(:file_presenter) { DisplayImagePresenter.new }

      it 'does not have a rendering on the sequence' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])
        expect(result['sequences'][0]['rendering']).to eq []
      end
    end

    context 'when there is a sequence_rendering method' do
      let(:file_presenter) { DisplayImagePresenter.new }

      before do
        class Book
          def initialize(id)
            @id = id
          end

          def description
            'a brief description'
          end

          def file_set_presenters
            []
          end

          def work_presenters
            []
          end

          def manifest_url
            "http://test.host/books/#{@id}/manifest"
          end

          def sequence_rendering
            [{ '@id' => 'http://test.host/file_set/id/download',
               'format' => 'application/pdf',
               'label' => 'Download' }]
          end
        end
      end

      it 'has a rendering on the sequence' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])

        expect(result['sequences'][0]['rendering']).to eq [{
          '@id' => 'http://test.host/file_set/id/download', 'format' => 'application/pdf', 'label' => 'Download'
        }]
      end
    end

    context 'when there is no manifest_metadata method' do
      let(:file_presenter) { DisplayImagePresenter.new }

      it 'does not have a metadata element' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])
        expect(result['metadata']).to eq nil
      end
    end

    context 'when there is a manifest_metadata method' do
      let(:metadata) { [{ 'label' => 'Title', 'value' => 'Title of the Item' }] }

      it 'has metadata' do
        allow(book_presenter).to receive(:manifest_metadata).and_return(metadata)
        expect(result['metadata'][0]['label']).to eq 'Title'
        expect(result['metadata'][0]['value']).to eq 'Title of the Item'
      end
    end

    context 'when there is a manifest_metadata method with invalid data' do
      let(:metadata) { 'invalid data' }

      it 'has no metadata' do
        allow(book_presenter).to receive(:manifest_metadata).and_return(metadata)
        expect(result['metadata']).to eq nil
      end
    end

    context 'when there is no search_service method' do
      let(:file_presenter) { DisplayImagePresenter.new }

      it 'does not have a service element' do
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])
        expect(result['service']).to eq nil
      end
    end

    context 'when there is a search_service method' do
      let(:search_service) { 'http://test.host/books/book-77/search' }

      it 'has a service element with the correct profile, @id and without an embedded service element' do
        allow(book_presenter).to receive(:search_service).and_return(search_service)
        expect(result['service'][0]['profile']).to eq 'http://iiif.io/api/search/0/search'
        expect(result['service'][0]['@id']).to eq 'http://test.host/books/book-77/search'
        expect(result['service'][0]['service']).to eq nil
      end
    end

    context 'when there is a search_service method that returns nil' do
      let(:search_service) { '' }

      it 'has no service' do
        allow(book_presenter).to receive(:search_service).and_return(search_service)
        expect(result['service']).to eq nil
      end
    end

    context 'when there is an autocomplete_service method' do
      let(:search_service) { 'http://test.host/books/book-77/search' }
      let(:autocomplete_service) { 'http://test.host/books/book-77/autocomplete' }

      it 'has a service element within the first service containing @id and profile for the autocomplete service' do
        allow(book_presenter).to receive(:search_service).and_return(search_service)
        allow(book_presenter).to receive(:autocomplete_service).and_return(autocomplete_service)
        expect(result['service'][0]['service']['@id']).to eq 'http://test.host/books/book-77/autocomplete'
        expect(result['service'][0]['service']['profile']).to eq 'http://iiif.io/api/search/0/autocomplete'
      end
    end

    context 'when there is no autocomplete_service method' do
      let(:search_service) { 'http://test.host/books/book-77/search' }

      it 'has a service element within the first service' do
        allow(book_presenter).to receive(:search_service).and_return(search_service)
        expect(result['service'][0]['service']).to eq nil
      end
    end

    context 'when there is an autocomplete_service method but no search service' do
      let(:autocomplete_service) { 'http://test.host/books/book-77/autocomplete' }

      it 'has a service element within the first service' do
        allow(book_presenter).to receive(:autocomplete_service).and_return(autocomplete_service)
        expect(result['service']).to eq nil
      end
    end

    context 'when there are child works' do
      let(:child_work_presenter) { presenter_class.new('test2') }

      before do
        allow(book_presenter).to receive(:work_presenters).and_return([child_work_presenter])
      end
      it 'returns a IIIF Collection' do
        expect(result['@type']).to eq 'sc:Collection'
      end
      it "doesn't build sequences" do
        expect(result['sequences']).to eq nil
      end
      it 'has a multi-part viewing hint' do
        expect(json_result['viewingHint']).to eq 'multi-part'
      end
      it 'builds child manifests' do
        expect(result['manifests'].length).to eq 1
        first_child = result['manifests'].first
        expect(first_child['@id']).to eq 'http://test.host/books/test2/manifest'
        expect(first_child['@type']).to eq 'sc:Manifest'
        expect(first_child['label']).to eq child_work_presenter.to_s
        expect(first_child.keys).to contain_exactly('@id', '@type', 'label')
      end
      context 'when the child presenter adds collection item properties' do
        let(:child_work_presenter) do
          Class.new(presenter_class) do
            def collection_item_properties
              %w[description]
            end
          end.new('test2')
        end

        it 'keeps the required properties and adds its own' do
          expect(result['manifests'].first.keys).to contain_exactly('@id', '@type', 'label', 'description')
        end
      end
    end

    context 'when the presenter has a thumbnail' do
      before do
        allow(book_presenter).to receive(:thumbnail).and_return('http://test.host/book-77.jpg')
      end

      it 'uses it on the manifest' do
        expect(result['@type']).to eq 'sc:Manifest'
        expect(result['thumbnail']).to eq [{ '@id' => 'http://test.host/book-77.jpg' }]
      end

      it 'leaves it off when manifest_thumbnail is false' do
        allow(::IIIFManifest.config).to receive(:manifest_thumbnail).and_return(false)
        expect(result.key?('thumbnail')).to be false
      end
    end

    context 'when the presenter is a collection' do
      before do
        allow(book_presenter).to receive(:collection?).and_return(true)
      end

      it 'returns a IIIF Collection even with no members' do
        expect(result['@type']).to eq 'sc:Collection'
      end

      it 'leaves off thumbnail when the presenter has none' do
        expect(result.key?('thumbnail')).to be false
      end

      it 'ignores a presenter thumbnail that is not a url' do
        allow(book_presenter).to receive(:thumbnail).and_return(Object.new)
        expect(result.key?('thumbnail')).to be false
      end

      context 'with thumbnails from the presenters' do
        let(:child_work_presenter) { presenter_class.new('test2') }

        before do
          allow(book_presenter).to receive(:thumbnail).and_return('http://test.host/book-77.jpg')
          allow(child_work_presenter).to receive(:thumbnail).and_return('http://test.host/test2.jpg')
          allow(child_work_presenter).to receive(:collection_item_properties).and_return(%w[thumbnail])
          allow(book_presenter).to receive(:work_presenters).and_return([child_work_presenter])
        end

        it 'uses them on the collection and its children' do
          expect(result['thumbnail']).to eq [{ '@id' => 'http://test.host/book-77.jpg' }]
          expect(result['manifests'].first['thumbnail']).to eq [{ '@id' => 'http://test.host/test2.jpg' }]
        end

        it 'uses each url when the presenter has several' do
          urls = ['http://test.host/a.jpg', nil, 'http://test.host/b.jpg']
          allow(book_presenter).to receive(:thumbnail).and_return(urls)
          expect(result['thumbnail']).to eq [{ '@id' => 'http://test.host/a.jpg' },
                                             { '@id' => 'http://test.host/b.jpg' }]
        end

        it 'keeps the extra properties of a hash and drops one without an id' do
          thumbnail = { '@id': 'http://test.host/a.jpg', format: 'image/jpeg', width: 200, height: 150 }
          thumbnail_with_no_id = { format: 'image/png' }
          allow(book_presenter).to receive(:thumbnail).and_return([thumbnail, thumbnail_with_no_id])
          expect(result['thumbnail']).to eq [{ '@id' => 'http://test.host/a.jpg', 'format' => 'image/jpeg',
                                               'width' => 200, 'height' => 150 }]
        end
      end

      context 'with a child collection' do
        let(:child_collection_presenter) { presenter_class.new('test3') }

        before do
          allow(child_collection_presenter).to receive(:collection?).and_return(true)
          allow(book_presenter).to receive(:work_presenters).and_return([child_collection_presenter])
        end

        it 'lists the child as a collection' do
          expect(result['collections'].first['@type']).to eq 'sc:Collection'
        end
      end
    end

    context 'when there are child works AND files' do
      let(:child_work_presenter) { presenter_class.new('test-99') }
      let(:file_presenter) { DisplayImagePresenter.new }
      let(:file_presenter2) { DisplayImagePresenter.new }

      before do
        allow(book_presenter).to receive(:work_presenters).and_return([child_work_presenter])
        allow(book_presenter).to receive(:file_set_presenters).and_return([file_presenter])
        allow(child_work_presenter).to receive(:file_set_presenters).and_return([file_presenter2])
      end
      it 'returns a IIIF Manifest' do
        expect(result['@type']).to eq 'sc:Manifest'
      end
      it "doesn't build manifests" do
        expect(result['manifests']).to eq nil
      end
      it 'builds sequences from all the child file sets' do
        expect(result['sequences'].first['canvases'].length).to eq 2
      end
    end

    context 'when there are child works AMD when the work identifies itself as a sammelband' do
      let(:child_work_presenter) { presenter_class.new('test-99') }
      let(:file_presenter) { DisplayImagePresenter.new }

      before do
        allow(book_presenter).to receive(:sammelband?).and_return(true)
        allow(book_presenter).to receive(:work_presenters).and_return([child_work_presenter])
        allow(child_work_presenter).to receive(:file_set_presenters).and_return([file_presenter])
      end
      it 'returns a IIIF Manifest' do
        expect(result['@type']).to eq 'sc:Manifest'
      end
      it "doesn't build manifests" do
        expect(result['manifests']).to eq nil
      end
      it 'builds sequences from all the child file sets' do
        expect(result['sequences'].first['canvases'].length).to eq 1
      end
    end

    context 'when there is no viewing_direction method' do
      it 'does not have a viewingDirection element' do
        expect(result['viewingDirection']).to eq nil
      end
    end

    context 'when there is a viewing_direction method' do
      it 'has a viewingDirection' do
        allow(book_presenter).to receive(:viewing_direction).and_return('right-to-left')
        expect(result.viewingDirection).to eq 'right-to-left'
      end
    end
  end
end
