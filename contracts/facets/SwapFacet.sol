// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {IERC20} from "../interfaces/IERC20.sol";

library LibSwap {
    bytes32 internal constant SWAP_STORAGE_POSITION =
        keccak256("diamond.standard.swap.storage");

    struct SwapStorage {
        uint256 exchangeRate; // tokens per 1 ETH
        bool swapEnabled;
        address token; // ERC20 token address (diamond address via ERC20Facet)
        address treasury; // where received ETH is sent (optional, if zero keep in diamond)
    }

    function swapStorage() internal pure returns (SwapStorage storage ss) {
        bytes32 position = SWAP_STORAGE_POSITION;
        assembly {
            ss.slot := position
        }
    }
}

contract SwapFacet {
    event Swapped(address indexed buyer, uint256 ethIn, uint256 tokensOut);
    event SwapEnabled(bool enabled);
    event ExchangeRateUpdated(uint256 exchangeRate);
    event TreasuryUpdated(address treasury);
    event TokenSet(address token);

    modifier swapIsEnabled() {
        require(LibSwap.swapStorage().swapEnabled, "Swap: disabled");
        _;
    }

    // Admin functions (owner-only expected via external access control in another facet)
    function setSwapEnabled(bool enabled) external {
        LibSwap.swapStorage().swapEnabled = enabled;
        emit SwapEnabled(enabled);
    }

    function setExchangeRate(uint256 newRate) external {
        require(newRate > 0, "Swap: rate=0");
        LibSwap.swapStorage().exchangeRate = newRate;
        emit ExchangeRateUpdated(newRate);
    }

    function setTreasury(address newTreasury) external {
        LibSwap.swapStorage().treasury = newTreasury;
        emit TreasuryUpdated(newTreasury);
    }

    function setToken(address tokenAddress) external {
        require(tokenAddress != address(0), "Swap: token=0");
        LibSwap.swapStorage().token = tokenAddress;
        emit TokenSet(tokenAddress);
    }

    // View helpers
    function getSwapConfig()
        external
        view
        returns (
            uint256 exchangeRate,
            bool enabled,
            address token,
            address treasury
        )
    {
        LibSwap.SwapStorage storage ss = LibSwap.swapStorage();
        return (ss.exchangeRate, ss.swapEnabled, ss.token, ss.treasury);
    }

    // Main swap: send ETH, receive tokens from diamond-held balance
    function swapExactETHForTokens() external payable swapIsEnabled {
        require(msg.value > 0, "Swap: no ETH");
        LibSwap.SwapStorage storage ss = LibSwap.swapStorage();
        require(ss.exchangeRate > 0, "Swap: rate not set");
        require(ss.token != address(0), "Swap: token not set");

        uint256 tokensOut = (msg.value * ss.exchangeRate);

        // Transfer tokens from diamond to buyer (diamond must hold liquidity)
        IERC20 token = IERC20(ss.token);
        require(
            token.balanceOf(address(this)) >= tokensOut,
            "Swap: insufficient liquidity"
        );
        require(
            token.transfer(msg.sender, tokensOut),
            "Swap: token transfer failed"
        );

        // Forward ETH to treasury if set
        if (ss.treasury != address(0)) {
            (bool sent, ) = ss.treasury.call{value: msg.value}("");
            require(sent, "Swap: ETH forward failed");
        }

        emit Swapped(msg.sender, msg.value, tokensOut);
    }
}
