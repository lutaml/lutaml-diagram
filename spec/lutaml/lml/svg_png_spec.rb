# frozen_string_literal: true

require "spec_helper"
require "zlib"

RSpec.describe Lutaml::Formatter::SvgPng do
  let(:svg) do
    <<~SVG
      <svg xmlns="http://www.w3.org/2000/svg" width="120" height="60">
        <rect x="2" y="2" width="116" height="56" fill="white" stroke="black"/>
        <text x="10" y="34" font-family="Helvetica" font-size="12">Hello</text>
      </svg>
    SVG
  end

  it "renders SVG bytes into a PNG byte stream" do
    expect(described_class.new(svg).render).to start_with("\x89PNG\r\n\x1a\n".b)
  end

  it "honours the SVG viewport dimensions" do
    png = described_class.new(svg).render

    expect(png[16, 4].unpack1("N")).to eq(120)
    expect(png[20, 4].unpack1("N")).to eq(60)
  end

  # Graphviz, the renderer these PNGs replace, paints an opaque white
  # canvas; a transparent background would composite black in PDF
  # embedding and dark viewers.
  it "paints an opaque white canvas behind the diagram" do
    png = described_class.new(svg).render

    expect(corner_pixel(png)).to eq([255, 255, 255, 255])
  end

  it "supplies the fontist faces as fallback fonts" do
    faces = described_class.faces

    expect(faces).not_to be_empty
    expect(faces).to all(be_a(Svgpng::FontFace))
  end
end

def corner_pixel(png)
  idat = +""
  offset = 8
  while offset < png.bytesize
    length = png[offset, 4].unpack1("N")
    type = png[offset + 4, 4]
    idat << png[offset + 8, length] if type == "IDAT"
    break if type == "IEND"

    offset += 12 + length
  end

  raw = Zlib::Inflate.inflate(idat)
  width = png[16, 4].unpack1("N")
  row = raw[1, width * 4]
  row.unpack("C4")
end
