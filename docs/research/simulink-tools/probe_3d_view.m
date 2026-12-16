% Probe: can plain MATLAB (no add-ons) draw a 3D drone and save PNG + MP4 in -batch?
outDir = fileparts(mfilename('fullpath'));
fprintf('display: %d, batch: %d, renderer info:\n', usejava('desktop'), batchStartupOptionUsed);
f = figure('Visible', 'off', 'Position', [0 0 640 480]);
theme(f, 'light'); ax = axes(f); hold(ax, 'on'); grid(ax, 'on'); axis(ax, 'equal');
view(ax, 35, 25); xlim(ax, [-1 1]); ylim(ax, [-1 1]); zlim(ax, [0 3]);
xlabel(ax, 'x (m)'); ylabel(ax, 'y (m)'); zlabel(ax, 'z (m)');
t = hgtransform('Parent', ax);
L = 0.125;  % arm length, m (250 mm frame / 2)
plot3([-L L], [0 0], [0 0], 'k-', 'LineWidth', 3, 'Parent', t);
plot3([0 0], [-L L], [0 0], 'k-', 'LineWidth', 3, 'Parent', t);
th = linspace(0, 2*pi, 30); r = 0.064;  % 5 inch propeller radius, m
for c = [L 0; -L 0; 0 L; 0 -L]'
    patch(c(1) + r*cos(th), c(2) + r*sin(th), zeros(size(th)), [0.2 0.5 0.9], 'FaceAlpha', 0.5, 'Parent', t);
end
patch([-1 1 1 -1], [-1 -1 1 1], [0 0 0 0], [0.6 0.5 0.4], 'Parent', ax);  % ground
t.Matrix = makehgtform('translate', [0 0 1.5], 'xrotate', 0.3);
tic; exportgraphics(f, fullfile(outDir, 'probe_drone.png'), 'Resolution', 150); fprintf('PNG export: %.2f s\n', toc);
v = VideoWriter(fullfile(outDir, 'probe_drone.mp4'), 'MPEG-4'); v.FrameRate = 30; open(v);
tic;
for k = 1:90
    z = 1.5 + 0.5*sin(2*pi*k/90);
    t.Matrix = makehgtform('translate', [0 0 z], 'zrotate', 2*pi*k/90, 'xrotate', 0.1*sin(4*pi*k/90));
    writeVideo(v, getframe(f));
end
close(v); fprintf('MP4, 90 frames: %.2f s\n', toc);
d = dir(fullfile(outDir, 'probe_drone.*')); for k = 1:numel(d), fprintf('%s %d bytes\n', d(k).name, d(k).bytes); end
vr = VideoReader(fullfile(outDir, 'probe_drone.mp4'));
fprintf('video: %d frames, %dx%d, %.1f s\n', vr.NumFrames, vr.Width, vr.Height, vr.Duration);
imwrite(read(vr, 45), fullfile(outDir, 'probe_frame45.png'));
