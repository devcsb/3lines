#!/usr/bin/env ruby
require 'json'
root = File.expand_path('../../..', __dir__)
def check_png(path, size, color_types: [2])
  data = File.binread(path)
  raise "Not PNG: #{path}" unless data.start_with?("\x89PNG\r\n\x1a\n".b)
  width, height = data[16,8].unpack('NN')
  raise "Wrong size #{path}: #{width}x#{height}" unless [width,height] == [size,size]
  raise "Unexpected PNG color type: #{path}" unless color_types.include?(data.getbyte(25))
end
%w[ios macos].each do |platform|
  directory = "#{root}/#{platform}/Runner/Assets.xcassets/AppIcon.appiconset"
  JSON.parse(File.read("#{directory}/Contents.json"))['images'].each do |image|
    scale = image.fetch('scale', '1x').to_f
    dark = image.fetch('appearances', []).any? { |item| item['value'] == 'dark' }
    check_png("#{directory}/#{image['filename']}", (image['size'].to_f * scale).to_i,
              color_types: dark ? [6] : [2])
  end
end
{'mdpi'=>48,'hdpi'=>72,'xhdpi'=>96,'xxhdpi'=>144,'xxxhdpi'=>192}.each do |density,size|
  check_png("#{root}/android/app/src/main/res/mipmap-#{density}/ic_launcher.png", size, color_types: [2, 6])
end
ios_runner = "#{root}/ios/Runner"
launch_texture = "#{ios_runner}/Assets.xcassets/LaunchImage.imageset"
storyboard = File.read("#{ios_runner}/Base.lproj/LaunchScreen.storyboard")
canvas_size = storyboard.match(/<image name="LaunchImage" width="(\d+)" height="\1"/)[1].to_i
raise 'Launch canvas must target a 52 pt/dp visible mark' unless canvas_size == 62
images = JSON.parse(File.read("#{launch_texture}/Contents.json"))['images']
raise 'Missing light or dark launch densities' unless images.size == 6
images.each do |image|
  check_png("#{launch_texture}/#{image['filename']}", canvas_size * image['scale'].to_i, color_types: [6])
end
check_png("#{root}/web/favicon.png",32)
[192,512].each { |size| %w[Icon Icon-maskable].each { |name| check_png("#{root}/web/icons/#{name}-#{size}.png",size) } }
ico = File.binread("#{root}/windows/runner/resources/app_icon.ico")
raise 'Missing multi-size Windows icon' unless ico[0,6].unpack('vvv') == [0,1,6]
[16,32,48,64,128,256].each_with_index do |size,index|
  entry = ico[6 + index*16,16]
  bytes, offset = entry[8,8].unpack('VV')
  png = ico[offset,bytes]
  raise 'Bad ICO image' unless png[16,8].unpack('NN') == [size,size]
end
icon = JSON.parse(File.read("#{root}/tool/branding/icon.json"))
lum = ->(hex) {
  rgb = hex.scan(/../).map { |channel| channel.to_i(16)/255.0 }
  rgb = rgb.map { |c| c <= 0.04045 ? c/12.92 : ((c+0.055)/1.055)**2.4 }
  rgb.zip([0.2126,0.7152,0.0722]).sum { |c,w| c*w }
}
a,b = [lum.call(icon['foreground']),lum.call(icon['background'])].sort
contrast = (b+0.05)/(a+0.05)
raise "Low icon contrast #{contrast}" unless contrast >= 4.5
puts "PASS launcher and start assets, Apple PNG types, Windows ICO, legacy contrast #{contrast.round(2)}:1"
