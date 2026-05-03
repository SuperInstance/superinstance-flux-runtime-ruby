# frozen_string_literal: true

module Flux
  # Binary loader for FLUX bytecode files
  class Loader
    FLUX_MAGIC = 'FLUX'.b

    # Load a FLUX bytecode file
    # Returns raw bytecode, stripping the FLUX header if present
    def load_file(path)
      data = File.binread(path)

      if data.start_with?(FLUX_MAGIC)
        strip_header(data)
      else
        data
      end
    end

    # Check if file has FLUX header
    def has_header?(path)
      data = File.binread(path, 4)
      data == FLUX_MAGIC
    end

    # Parse header information
    def parse_header(path)
      data = File.binread(path)

      unless data.start_with?(FLUX_MAGIC)
        return nil
      end

      {
        magic: data[0..3],
        version_major: data.getbyte(4) | (data.getbyte(5) << 8),
        version_minor: data.getbyte(6) | (data.getbyte(7) << 8),
        flags: data.getbyte(8) | (data.getbyte(9) << 8),
        entry_point: data.getbyte(10) | (data.getbyte(11) << 8) |
                    (data.getbyte(12) << 16) | (data.getbyte(13) << 24),
        reserved: data[14..17]
      }
    end

    private

    def strip_header(data)
      # FLUX header is 16 bytes
      # Magic (4) + Version (2) + Flags (2) + Entry point (4) + Reserved (4)
      return data[16..] if data.bytesize > 16

      data
    end
  end
end