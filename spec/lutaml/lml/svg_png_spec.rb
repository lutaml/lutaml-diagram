# frozen_string_literal: true

require "spec_helper"

RSpec.describe Lutaml::Formatter::SvgPng do
  let(:svg) do
    <<~SVG
      <svg xmlns="http://www.w3.org/2000/svg" width="120" height="60">
        <rect x="0.5" y="0.5" width="119" height="59" fill="white" stroke="black"/>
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

  it "supplies the fontist faces as fallback fonts" do
    faces = described_class.faces

    expect(faces).not_to be_empty
    expect(faces).to all(be_a(Svgpng::FontFace))
  end
end
