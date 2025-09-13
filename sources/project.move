module MyModule::MicroTasks {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;

    /// Struct representing a micro-task with reward and completion status.
    struct Task has store, key {
        reward_amount: u64,         // Amount of tokens offered as reward
        is_completed: bool,         // Whether the task has been completed
        creator: address,           // Address of the task creator
        description: vector<u8>,    // Task description (as bytes)
        reward_coins: coin::Coin<AptosCoin>, // Locked reward coins
    }

    /// Error codes
    const TASK_ALREADY_COMPLETED: u64 = 1;

    /// Function to create a new micro-task with a reward amount.
    /// The creator must deposit the reward amount upfront which gets locked in the task.
    public fun create_task(
        creator: &signer, 
        reward_amount: u64, 
        description: vector<u8>
        
    ) {
        let creator_addr = signer::address_of(creator);
        
        // Withdraw reward from creator's account to lock it in the task
        let reward_coins = coin::withdraw<AptosCoin>(creator, reward_amount);
        
        // Create the task struct with locked coins
        let task = Task {
            reward_amount,
            is_completed: false,
            creator: creator_addr,
            description,
            reward_coins,
        };

        // Store the task under creator's account
        move_to(creator, task);
    }

    /// Function for workers to complete a task and claim the reward.
    /// This transfers the locked reward coins directly to the worker.
    public fun complete_task(
        worker: &signer, 
        task_creator: address
    ) acquires Task {
        let worker_addr = signer::address_of(worker);
        
        // Remove the task from storage (this consumes it)
        let Task { 
            reward_amount: _, 
            is_completed, 
            creator: _, 
            description: _,
            reward_coins 
        } = move_from<Task>(task_creator);
        
        // Check if task was already completed
        assert!(!is_completed, TASK_ALREADY_COMPLETED);

        // Transfer the locked reward coins to the worker
        coin::deposit<AptosCoin>(worker_addr, reward_coins);
    }
}