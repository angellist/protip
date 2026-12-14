require 'google/protobuf/descriptor_pb'
require 'tmpdir'

# Compile each fixture once, but keep its message classes isolated per test.
module TestProtos
  def self.pool(name)
    @fixtures ||= {}
    files = @fixtures[name] ||= compile(name)
    pool = Google::Protobuf::DescriptorPool.new
    files.each { |file| pool.add_serialized_file(file.to_proto) }
    # Descriptor#options needs the options classes initialized in this pool.
    pool.lookup("google.protobuf.MessageOptions").msgclass
    pool.lookup("google.protobuf.EnumOptions").msgclass
    pool
  end

  def self.compile(name)
    Dir.mktmpdir do |dir|
      output = File.join(dir, 'descriptors.pb')
      success = system('grpc_tools_ruby_protoc', '-Itest/fixtures', '-Idefinitions',
                       'google/protobuf/descriptor.proto', '--include_imports', "--descriptor_set_out=#{output}", "#{name}.proto")
      raise "Failed to compile #{name}.proto" unless success

      Google::Protobuf::FileDescriptorSet.decode(File.binread(output)).file
    end
  end
end
