#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "json"
require "net/http"
require "open-uri"
require "rubygems/version"
require "tempfile"

class CaskBump
  attr_reader :current

  def initialize(source)
    @source = source
    @current = source[/^  version "([\d.]+)"$/, 1]
    @url = source[/^  url "([^"]+)"/, 1]
    @repo = @url.to_s[%r{\Ahttps://github\.com/([\w.-]+/[\w.-]+)/releases/download/}, 1]
    block = source[/^  livecheck do\n(.*?)^  end$/m, 1].to_s
    @strategy = block[/^    strategy :(github_latest|github_releases)$/, 1]
    pattern = block.match(%r{^    regex\(/(.+)/(i?)\)$})
    unless @current && @repo && @strategy && pattern && block.match?(/^    url :url$/)
      raise "不支持的版本、下载地址或 livecheck 配置"
    end

    @regex = Regexp.new(pattern[1], pattern[2] == "i" ? Regexp::IGNORECASE : 0)
  end

  def request(suffix)
    uri = URI("https://api.github.com/repos/#{@repo}/releases#{suffix}")
    req = Net::HTTP::Get.new(uri)
    req["Accept"] = "application/vnd.github+json"
    req["User-Agent"] = "tap-cask-bump"
    token = ENV["GITHUB_TOKEN"]
    req["Authorization"] = "Bearer #{token}" unless token.to_s.empty?
    response = Net::HTTP.start(uri.host, 443, use_ssl: true, open_timeout: 15, read_timeout: 45) do |http|
      http.request(req)
    end
    response.value
    JSON.parse(response.body)
  end

  def releases
    return yield request("/latest") if @strategy == "github_latest"

    page = 1
    loop do
      items = request("?per_page=100&page=#{page}")
      items.each { |item| yield item }
      break if items.length < 100

      page += 1
    end
  end

  def latest
    best = nil
    releases do |release|
      next if release["draft"] || release["prerelease"]

      version = release.fetch("tag_name")[@regex, 1]
      next unless version && version.match?(/\A\d+(?:\.\d+)+\z/)

      best = [version, release] if !best || Gem::Version.new(version) > Gem::Version.new(best.first)
    end
    best || raise("未找到匹配的正式版")
  end

  def download(url)
    # 下载公开附件时不携带 API token。
    URI.open(url, "User-Agent" => "tap-cask-bump", open_timeout: 15, read_timeout: 90) do |io|
      yield io
    end
  end

  def update(file, version, release)
    url = @url.gsub('#{version}', version)
    asset = release.fetch("assets").find { |item| item["browser_download_url"] == url }
    raise "未找到发布附件 #{url}" unless asset

    digest = Digest::SHA256.new
    size = 0
    download(url) do |io|
      while (chunk = io.read(65536))
        digest.update(chunk)
        size += chunk.bytesize
      end
    end
    raise "附件大小异常" unless size.positive? && size == asset.fetch("size")

    sha = digest.hexdigest
    raise "附件摘要不匹配" if asset["digest"] && asset["digest"] != "sha256:#{sha}"

    content = @source.sub(/^  version "[\d.]+"$/, %(  version "#{version}"))
    raise "未匹配到 sha256 行" unless content.sub!(/^  sha256 "[a-f0-9]{64}"$/, %(  sha256 "#{sha}"))

    RubyVM::InstructionSequence.compile(content, file)
    Tempfile.create([".bump-", ".rb"], File.dirname(file)) do |tmp|
      tmp.write(content)
      tmp.chmod(File.stat(file).mode & 0o777)
      tmp.close
      File.rename(tmp.path, file)
    end
    sha
  end
end

# 输出 current latest [sha256]，仅实际更新时返回摘要。
if $PROGRAM_NAME == __FILE__
  file = ARGV.fetch(0)
  cask = CaskBump.new(File.read(file))
  begin
    version, release = cask.latest
  rescue StandardError => e
    warn "#{file}: #{e.message}"
    exit 2
  end
  sha = cask.update(file, version, release) if Gem::Version.new(version) > Gem::Version.new(cask.current)
  puts [cask.current, version, sha].compact.join(" ")
end
