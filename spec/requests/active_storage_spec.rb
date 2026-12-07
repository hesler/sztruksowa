require "rails_helper"

# Images arrive only through the note forms, which check them. Active Storage's
# own upload endpoint would store any file without a note.
RSpec.describe "Active Storage direct uploads", type: :request do
  let(:blob) { { filename: "any.bin", byte_size: 3, checksum: "kAFQmDzST7DWlj99KOF/cg==", content_type: "text/html" } }

  [ "/rails/active_storage/direct_uploads", "/rails/active_storage/direct_uploads.json" ].each do |path|
    it "are not available at #{path}" do
      expect { post path, params: { blob: blob }, as: :json }.not_to change(ActiveStorage::Blob, :count)

      expect(response).to have_http_status(:not_found)
    end
  end
end
