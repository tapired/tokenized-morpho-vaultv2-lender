// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {IStrategy} from "@tokenized-strategy/interfaces/IStrategy.sol";

interface IStrategyInterface is IStrategy {
    function setOpen(bool _open) external;
    function allowed(address _user) external view returns (bool);
    function setAllowed(address _user, bool _allowed) external;
    function limits() external view returns (address);
    function setLimits(address _limits) external;

    function router() external view returns (address);
    function tickSpacing(address _token0, address _token1) external view returns (int24);
    function setTickSpacing(address _token0, address _token1, int24 _tickSpacing) external;
    function addRewardToken(address _rewardToken) external;
    function setMinAmountToSell(address _rewardToken, uint256 _minAmountToSell) external;
    function minAssetOutPer1e18Reward(address _rewardToken) external view returns (uint256);
    function setMinAssetOutPer1e18Reward(address _rewardToken, uint256 _minOut) external;
    function manualSellRewards(address _rewardToken, uint256 _amount, uint256 _minAmountOut) external;
}
