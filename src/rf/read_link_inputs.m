function inputs = read_link_inputs(path)
%READ_LINK_INPUTS Read the link budget input file.
%   inputs = READ_LINK_INPUTS(path) reads the JSON file at path (text)
%   and returns the struct that link_budget expects. Units of the values
%   are given by the unit field of each input. The file is not checked
%   here: link_budget rejects inputs that are incomplete.

arguments
    path (1,1) string {mustBeFile}
end

inputs = jsondecode(fileread(path));
end
