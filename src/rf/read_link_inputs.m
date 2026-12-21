function inputs = read_link_inputs(path)
%READ_LINK_INPUTS Read the link budget input file.
%   inputs = READ_LINK_INPUTS(path) reads the JSON file with the link budget
%   inputs and returns them as the struct that link_budget expects.
%
%   Input:
%     path    path of the JSON file, such as config/link_inputs.json (text).
%             The file must exist.
%   Output:
%     inputs  struct in the shape described for the input of link_budget.
%             The unit of each value is given by the unit field of its
%             input.
%
%   The file is not checked here: link_budget rejects inputs that are
%   incomplete.

arguments
    path (1,1) string {mustBeFile}
end

inputs = jsondecode(fileread(path));
end
