subs = readlines('subs_with_both_runs.txt');
subs = subs(strtrim(subs) ~= "");
subs = cellstr(subs);
func_path='/path/to/HCP/rfMRI';
atlas_path='~/Schaefer2018_1000Parcels_7Networks_order.dscalar.nii';
outdir='~/Schaefer1000_7/run1';
AtlasCM_surface_HCP_with_subcor(subs, func_path, atlas_path, outdir, 1)
outdir='~/Schaefer1000_7/run2';
AtlasCM_surface_HCP_with_subcor(subs, func_path, atlas_path, outdir, 2)



% ── Helper: AtlasCM_surface_HCP_with_subcor ─────────────────────────


function AtlasCM_surface_HCP_with_subcor(subjdirs, func_path, atlas_path, outdir, run)

    medial_mask_path = '/path/to/medial_mask.mat';

    % ------------------------------------------------------------
    % Load Schaefer cortical dlabel
    % Expected: fs_LR 32k, 32492 LH + 32492 RH = 64984 vertices
    % ------------------------------------------------------------
    [atlas, ~] = open_wbfile(atlas_path);
    cortical_labels = atlas.cdata(:);

    if length(cortical_labels) ~= 64984
        error('Expected fs_LR 32k Schaefer dlabel with 64984 vertices, got %d.', ...
              length(cortical_labels));
    end

    % Cortical ROI labels, excluding medial wall / unlabeled label 0
    rois = unique(cortical_labels(cortical_labels ~= 0));
    num_Regions_cortex = length(rois);

    % ------------------------------------------------------------
    % Load medial wall mask
    % ------------------------------------------------------------
    S = load(medial_mask_path);
    fn = fieldnames(S);

    if length(fn) ~= 1
        error('Expected medial_mask.mat to contain one variable, but found: %s', ...
              strjoin(fn, ', '));
    end

    medial_mask = S.(fn{1});
    medial_mask = medial_mask(:);

    if length(medial_mask) ~= 64984
        error('Expected medial wall mask with 64984 entries, got %d.', ...
              length(medial_mask));
    end

    medial_mask = logical(medial_mask);

    % ------------------------------------------------------------
    % Infer mask polarity
    % ------------------------------------------------------------
    % In a Schaefer dlabel, medial wall / unlabeled cortex should mostly
    % correspond to label 0. If the mask's TRUE values do not overlap label 0,
    % assume TRUE means valid cortex and flip it.
    overlap_true_with_label0 = mean(cortical_labels(medial_mask) == 0);

    if overlap_true_with_label0 < 0.5
        warning(['Medial-wall mask TRUE values do not strongly overlap Schaefer label 0. ', ...
                 'Assuming TRUE means valid cortex and flipping mask polarity.']);
        medial_mask = ~medial_mask;
    end

    nonmedial_mask = ~medial_mask;

    % Additional consistency check
    n_label0 = sum(cortical_labels == 0);
    n_medial = sum(medial_mask);

    fprintf('Atlas label-0 vertices: %d\n', n_label0);
    fprintf('Medial-mask vertices:   %d\n', n_medial);

    % ------------------------------------------------------------
    % Loop over subjects
    % ------------------------------------------------------------
    for j = 1:length(subjdirs)

        sub = subjdirs{j};
        disp(sub)

        outfile = [outdir '/' sub '.mat'];

        if ~isfile(outfile)

            func_path_full = [func_path '/' sub ...
                '/MNINonLinear/Results/rfMRI_REST' num2str(run) '_LR/' ...
                'rfMRI_REST' num2str(run) '_LR_Atlas_hp2000_clean.dtseries.nii'];

            if isfile(func_path_full)

                % ------------------------------------------------------------
                % Load HCP CIFTI dtseries
                % ------------------------------------------------------------
                [func, BM] = open_wbfile(func_path_full);
                num_Tpoints = size(func.cdata, 2);

                % ------------------------------------------------------------
                % Cortical surface indices
                % Your diagnostic showed SurfaceIndices are 1-based.
                % Still, keep a safety check.
                % ------------------------------------------------------------
                if min(BM{1}.SurfaceIndices) == 0 || min(BM{2}.SurfaceIndices) == 0
                    warning(['SurfaceIndices appear to be 0-based for subject %s. ', ...
                             'Converting to MATLAB 1-based indices.'], sub);

                    left_indices  = BM{1}.SurfaceIndices(:) + 1;
                    right_indices = BM{2}.SurfaceIndices(:) + 1 + 32492;
                else
                    left_indices  = BM{1}.SurfaceIndices(:);
                    right_indices = BM{2}.SurfaceIndices(:) + 32492;
                end

                cortical_indices = [left_indices; right_indices];

                % Data rows should correspond to the same left-then-right order
                cortical_data = [BM{1}.Data; BM{2}.Data];

                if length(cortical_indices) ~= size(cortical_data, 1)
                    error(['Subject %s: mismatch between cortical_indices and cortical_data. ', ...
                           'indices = %d, data rows = %d.'], ...
                           sub, length(cortical_indices), size(cortical_data, 1));
                end

                % ------------------------------------------------------------
                % Apply Schaefer labels and medial wall mask
                % ------------------------------------------------------------
                cortical_labels_masked = cortical_labels(cortical_indices);

                % Keep only vertices that are:
                % 1. non-medial according to the external medial wall mask
                % 2. labeled according to the Schaefer atlas
                keep_cortex = nonmedial_mask(cortical_indices) & cortical_labels_masked ~= 0;

                cortical_data = cortical_data(keep_cortex, :);
                cortical_labels_masked = cortical_labels_masked(keep_cortex);

                % Sanity checks
                if any(cortical_labels_masked == 0)
                    error('Subject %s: label-0 vertices survived medial-wall masking.', sub);
                end

                if size(cortical_data, 1) ~= length(cortical_labels_masked)
                    error('Subject %s: cortical data/label mismatch after masking.', sub);
                end

                fprintf('Subject %s: kept %d cortical grayordinates after masking.\n', ...
                        sub, size(cortical_data, 1));

                % ------------------------------------------------------------
                % Average cortical ROI time series
                % ------------------------------------------------------------
                mean_ts_cortex = NaN(num_Regions_cortex, num_Tpoints);

                for k = 1:num_Regions_cortex

                    idx = cortical_labels_masked == rois(k);

                    if ~any(idx)
                        warning('Subject %s: cortical ROI %d has no vertices after masking.', ...
                                sub, rois(k));
                    else
                        mean_ts_cortex(k, :) = mean(cortical_data(idx, :), 1, 'omitnan');
                    end
                end

                % ------------------------------------------------------------
                % Subcortical: one mean time series per CIFTI structure
                % ------------------------------------------------------------
                num_Regions_subcortex = length(BM) - 2;
                mean_ts_subcortex = NaN(num_Regions_subcortex, num_Tpoints);
                subcortex_names = cell(num_Regions_subcortex, 1);

                for g = 1:num_Regions_subcortex

                    mean_ts_subcortex(g, :) = mean(BM{g+2}.Data, 1, 'omitnan');

                    if isfield(BM{g+2}, 'BrainStructure')
                        subcortex_names{g} = BM{g+2}.BrainStructure;
                    else
                        subcortex_names{g} = ['Subcortex_' num2str(g)];
                    end
                end

                % ------------------------------------------------------------
                % Combine cortical + subcortical time series
                % ------------------------------------------------------------
                mean_ts = [mean_ts_cortex; mean_ts_subcortex];

                % Warn if any ROI has NaNs
                n_nan = sum(isnan(mean_ts(:)));
                if n_nan > 0
                    warning('Subject %s: mean_ts contains %d NaN values.', sub, n_nan);
                end

                % ------------------------------------------------------------
                % Connectivity matrix
                % ------------------------------------------------------------
                CM = corr(mean_ts');

                % Fisher z-transform
                z_CM = atanh(CM);

                % Set diagonal to 1, matching your original convention
                z_CM(logical(eye(size(z_CM)))) = 1;

                % ------------------------------------------------------------
                % Save only z_CM
                % ------------------------------------------------------------
                save(outfile, 'z_CM');

            else
                disp(['Missing run ' num2str(run) ' for sub ' sub])
            end
        end
    end
end
