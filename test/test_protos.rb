require 'google/protobuf/descriptor_pb'
require 'tmpdir'

# Fixtures reuse type names, so give each file its own long-lived descriptor pool.
module TestProtos
  # Mocha's responds_like_instance_of calls allocate, which leaves a native
  # FieldDescriptor uninitialized when Ruby's garbage collector visits it.
  def self.field_descriptor
    Google::Protobuf::FieldDescriptorProto.descriptor.lookup('name')
  end

  def self.pool(name)
    @pools ||= {}
    @pools[name] ||= load_pool(name)
  end

  def self.load_pool(name)
    pool = Google::Protobuf::DescriptorPool.new
    Dir.mktmpdir do |dir|
      output = File.join(dir, 'descriptors.pb')
      success = system('grpc_tools_ruby_protoc', '-Itest/fixtures', '-Idefinitions',
                       'google/protobuf/descriptor.proto', '--include_imports', "--descriptor_set_out=#{output}", "#{name}.proto")
      raise "Failed to compile #{name}.proto" unless success

      files = Google::Protobuf::FileDescriptorSet.decode(File.binread(output)).file
      files.each { |file| pool.add_serialized_file(file.to_proto) }
    end

    # Descriptor#options needs the options classes initialized in this pool.
    pool.lookup('google.protobuf.MessageOptions').msgclass
    pool.lookup('google.protobuf.EnumOptions').msgclass
    pool
  end
end
