#==========================================================================
    DEALING WITH MISSING VALUES
==========================================================================#

function _missing_as_zeros(v::AbstractVector, func::Function, args...)
    v_clean = @. ifelse(ismissing(v) | isnan(v), 0, v)
    return func(v_clean, args...)
end

function _keep_valid(v::AbstractVector{<:Union{Missing, Real}}, weights::AbstractVector{<:Union{Missing, Real}})
    return map(v, weights) do value, weight
        !(ismissing(value) || ismissing(weight) || isnan(value) || isnan(weight))
    end
end

function _keep_valid(v::AbstractVector{<:Union{Missing, AbstractString}}, weights::AbstractVector{<:Union{Missing, Real}})
    return map(v, weights) do value, weight
        !(ismissing(value) || ismissing(weight) || isnan(weight))
    end
end


#==========================================================================
    WEIGHTED SUM
==========================================================================#
_weighted_sum(v::AbstractVector, weights::AbstractVector) = dot(v, weights)

function weighted_sum_nonmissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_sum(v[keep], weights[keep])
end
function weighted_sum(
    v::AbstractVector, weights::AbstractVector;
    skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_sum_nonmissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_sum, weights)
    else
        return _weighted_sum(v, weights)
    end
end



#==========================================================================
    WEIGHTED AVERAGE
==========================================================================#

_weighted_mean(v::AbstractVector, weights::AbstractVector) = dot(v, weights) / sum(weights)
function weighted_mean_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_mean(v[keep], weights[keep])
end
function weighted_mean(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_mean_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_mean, weights)
    else
        return _weighted_mean(v, weights)
    end
end



#==========================================================================
    WEIGHTED MEDIAN
==========================================================================#

function _weighted_median(v::AbstractVector, weights::AbstractVector)
    isempty(v) && return missing
    sorted_indices = sortperm(v)
    x_sorted = v[sorted_indices]
    w_sorted = weights[sorted_indices]
    cum_weights = cumsum(w_sorted)
    half_total_weight = sum(w_sorted) / 2
    median_index = findfirst(cum_weights .>= half_total_weight)
    return x_sorted[median_index]
end
function weighted_median_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_median(v[keep], weights[keep])
end
function weighted_median(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_median_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_median, weights)
    else
        return _weighted_median(v, weights)
    end
end



#==========================================================================
    WEIGHTED MODE
==========================================================================#

function _weighted_mode(v::AbstractVector, weights::AbstractVector)
    isempty(v) && return missing

    weight_by_value = Dict{eltype(v), eltype(weights)}()
    first_index_by_value = Dict{eltype(v), Int}()

    for i in eachindex(v)
        value = v[i]
        weight = weights[i]

        if haskey(weight_by_value, value)
            weight_by_value[value] += weight
        else
            weight_by_value[value] = weight
            first_index_by_value[value] = i
        end
    end

    best_value = first(v)
    best_weight = weight_by_value[best_value]
    best_index = first_index_by_value[best_value]

    for (value, total_weight) in weight_by_value
        index = first_index_by_value[value]
        if total_weight > best_weight || (total_weight == best_weight && index < best_index)
            best_value = value
            best_weight = total_weight
            best_index = index
        end
    end

    return best_value
end
function weighted_mode_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_mode(v[keep], weights[keep])
end
function weighted_mode(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_mode_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_mode, weights)
    else
        return _weighted_mode(v, weights)
    end
end



#==========================================================================
    WEIGHTED VARIANCE
==========================================================================#

function _weighted_var(v::AbstractVector, weights::AbstractVector)
    isempty(v) && return missing
    μ = _weighted_mean(v, weights)
    return dot(weights, (v .- μ).^2) / sum(weights)
end

function weighted_var_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_var(v[keep], weights[keep])
end
function weighted_var(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_var_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_var, weights)
    else
        return _weighted_var(v, weights)
    end
end



#==========================================================================
    WEIGHTED STANDARD DEVIATION
==========================================================================#

function _weighted_std(v::AbstractVector, weights::AbstractVector)
    isempty(v) && return missing
    return sqrt(_weighted_var(v, weights))
end

function weighted_std_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_std(v[keep], weights[keep])
end
function weighted_std(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_std_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_std, weights)
    else
        return _weighted_std(v, weights)
    end
end



#==========================================================================
    WEIGHTED COEFFICIENT OF VARIATION
==========================================================================#

function _weighted_cv(v::AbstractVector, weights::AbstractVector)
    isempty(v) && return missing
    return _weighted_std(v, weights) / _weighted_mean(v, weights)
end

function weighted_cv_nomissing(v::AbstractVector, weights::AbstractVector)
    keep = _keep_valid(v, weights)
    return _weighted_cv(v[keep], weights[keep])
end
function weighted_cv(v::AbstractVector, weights::AbstractVector; skipmissing::Bool=false, missing_as_zeros::Bool=false)
    if skipmissing
        return weighted_cv_nomissing(v, weights)
    elseif missing_as_zeros
        return _missing_as_zeros(v, _weighted_cv, weights)
    else
        return _weighted_cv(v, weights)
    end
end



#==========================================================================
    WEIGHTED SHARE
==========================================================================#

weighted_share(v::AbstractVector, condition::Function, weights::AbstractVector; kwargs...) = weighted_mean(condition.(v), weights; kwargs...)
weighted_share(v::AbstractVector, condition, weights::AbstractVector; kwargs...) = weighted_share(v, x -> x == condition, weights; kwargs...)