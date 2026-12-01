# Word recordings are served through Active Storage's proxy
# (rails_storage_proxy_path), from a stable address on this site, so a phone
# can keep a clip it has heard instead of fetching it again every review (#318).
#
# Rails marks a whole-file proxy response cacheable forever, but not a byte
# range, and browsers ask for audio in ranges ("Range: bytes=0-"), so without
# this the clip would still be fetched every time. A blob's bytes never change
# for a given signed id, so the range is just as safe to keep. Chrome only
# keeps a partial response that has a strong validator, hence the ETag and
# Last-Modified (both fixed for the blob's lifetime). A range Rails will refuse
# (416) is left uncached, the same checks as ActiveStorage::Streaming.
Rails.application.config.to_prepare do
  ActiveStorage::Blobs::ProxyController.before_action only: :show, if: -> { request.headers["Range"].present? } do
    ranges = Rack::Utils.get_byte_ranges(request.headers["Range"], @blob.byte_size)
    next unless ranges_valid?(ranges) && ranges.length <= ActiveStorage.streaming_max_ranges

    expires_in 1.year, public: true, immutable: true
    response.strong_etag = @blob.checksum.presence || @blob.key
    response.last_modified = @blob.created_at
  end
end
