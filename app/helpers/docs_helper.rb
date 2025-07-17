module DocsHelper
  def display_filename(file_name, length = 25)
    file_name.length > length ? "#{file_name[0, length]}..." : file_name
  end
end
