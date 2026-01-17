// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {ExpenseTracker} from "../src/ExpenseTracker.sol";

/**
 * @title DeployExpenseTracker
 * @notice Deployment script for ExpenseTracker contract
 * @dev Run with: forge script script/DeployExpenseTracker.s.sol --rpc-url <RPC_URL> --broadcast --verify
 */
contract DeployExpenseTracker is Script {
    function run() external returns (ExpenseTracker tracker) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // Deploy ExpenseTracker
        tracker = new ExpenseTracker();

        console2.log("ExpenseTracker deployed at:", address(tracker));

        vm.stopBroadcast();

        // Log deployment info
        console2.log("=== DEPLOYMENT COMPLETE ===");
        console2.log("Contract: ExpenseTracker");
        console2.log("Address:", address(tracker));
        console2.log("Deployer:", vm.addr(deployerPrivateKey));
        console2.log("Chain ID:", block.chainid);
        console2.log("Block Number:", block.number);

        return tracker;
    }
}

/**
 * DEPLOYMENT INSTRUCTIONS
 * ======================
 *
 * 1. Set up environment variables:
 *    export PRIVATE_KEY=0x...
 *    export RPC_URL=https://...
 *
 * 2. Deploy to testnet (e.g., Base Sepolia):
 *    forge script script/DeployExpenseTracker.s.sol \
 *      --rpc-url $RPC_URL \
 *      --broadcast \
 *      --verify \
 *      --etherscan-api-key $ETHERSCAN_API_KEY
 *
 * 3. Deploy to mainnet (e.g., Base):
 *    forge script script/DeployExpenseTracker.s.sol \
 *      --rpc-url $BASE_RPC_URL \
 *      --broadcast \
 *      --verify \
 *      --etherscan-api-key $BASESCAN_API_KEY
 *
 * SUPPORTED NETWORKS
 * ==================
 *
 * Mainnet:
 * - Ethereum: https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY
 * - Base: https://mainnet.base.org
 * - Optimism: https://opt-mainnet.g.alchemy.com/v2/YOUR_KEY
 * - Arbitrum: https://arb-mainnet.g.alchemy.com/v2/YOUR_KEY
 *
 * Testnet:
 * - Sepolia: https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY
 * - Base Sepolia: https://sepolia.base.org
 * - Optimism Sepolia: https://opt-sepolia.g.alchemy.com/v2/YOUR_KEY
 * - Arbitrum Sepolia: https://arb-sepolia.g.alchemy.com/v2/YOUR_KEY
 *
 * VERIFICATION
 * ============
 *
 * The contract will be automatically verified on Etherscan/Basescan
 * if you include the --verify flag and provide the API key.
 *
 * Manual verification:
 * forge verify-contract \
 *   --chain-id 8453 \
 *   --etherscan-api-key $BASESCAN_API_KEY \
 *   <CONTRACT_ADDRESS> \
 *   src/ExpenseTracker.sol:ExpenseTracker
 */