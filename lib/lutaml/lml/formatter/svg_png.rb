# frozen_string_literal: true

module Lutaml
  module Formatter
    # SVG-to-PNG renderer for ELK-layout diagrams. Rendering rides the
    # svgpng gem's pinned native pipeline; font bytes come from fontist
    # because svgpng accepts only explicit faces and never probes system
    # fonts. Noto Sans (OFL) is supplied as the fallback family, so text
    # requesting a proprietary family such as Helvetica renders with a
    # recorded substitution instead of failing.
    class SvgPng
      FONT_FAMILY = "Noto Sans"

      FACES_MUTEX = Mutex.new

      class << self
        # Resolved once per process: fontist supports (and downloads on
        # first use) Noto Sans, and building faces re-reads the font bytes.
        def faces
          FACES_MUTEX.synchronize { @faces ||= resolve_faces }
        end

        private

        def resolve_faces
          require "fontist"
          install_faces
        rescue LoadError
          raise Error, "The fontist gem is required for PNG output: " \
                       'add `gem "fontist"` to your Gemfile'
        end

        def install_faces
          paths = Fontist::Font.install(FONT_FAMILY, confirmation: "yes",
                                                     no_progress: true)
          # Install reports every copy on the machine. Keep one file per
          # face name: svgpng rejects duplicate normalized faces, and the
          # fontist cache and the user font directory hold the same fonts.
          paths.group_by { |path| File.basename(path) }.keys.sort.map do |name|
            path = paths.find { |candidate| File.basename(candidate) == name }
            Svgpng::FontFace.new(bytes: File.binread(path), source_id: name)
          end
        rescue Fontist::Errors::GeneralError => e
          raise Error, "fontist could not supply #{FONT_FAMILY}: #{e.message}"
        end
      end

      def initialize(svg)
        @svg = svg
      end

      def render
        require "svgpng"
        # Graphviz, the renderer these PNGs replace, paints an opaque
        # white canvas; svgpng defaults to transparency, which composites
        # black in PDF embedding and dark viewers.
        Svgpng.render(@svg, profile: { background: "#ffffff" }, fonts: {},
                            fallback_fonts: self.class.faces).png_bytes
      rescue LoadError
        raise Error, 'The svgpng gem is required for PNG output: ' \
                     'add `gem "svgpng"` to your Gemfile'
      end
    end
  end
end
